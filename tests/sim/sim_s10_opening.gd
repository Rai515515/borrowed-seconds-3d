extends Node
## S10-D: New Game's opening (prologue film, then waking at the stall), skipped at every cut with input held.
## After each skip: movement, HUD, music and weapon are back, and each scene ended exactly once.
var fails: Array[String] = []

## Stands in for the HUD: counts who asked for the screen and gave it back.
class FakeHud extends CanvasLayer:
	var pushed: Array = []
	var popped: Array = []
	func push_modal(m: Node) -> void: pushed.append(m.get_instance_id())
	func pop_modal(m: Node) -> void: popped.append(m.get_instance_id())

func check(ok: bool, what: String) -> void:
	if not ok:
		fails.append(what)
		print("  FAIL ", what)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func finger(index: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = get_viewport().get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func film_in(hub: Node) -> MemoryPlayer:
	for c in hub.get_children():
		if c is MemoryPlayer and c.running:
			return c
	return null

func talk() -> TalkScene:
	var t := get_tree().get_first_node_in_group("talk_scene") as TalkScene
	return t if t != null and not t.done else null

## A new save, the real hub, the real opening.
func new_game() -> Array:
	Save.reset()
	var hud := FakeHud.new()
	hud.add_to_group("hud")
	add_child(hud)
	var hub := (load("res://levels/hub/hub.tscn") as PackedScene).instantiate()
	add_child(hub)
	await frames(3)
	return [hub, hud]

func drop(g: Array) -> void:
	g[0].free()
	g[1].free()
	get_tree().paused = false
	await frames(2)

## Play the wake scene on to the line or pause at `at`.
func wake_to(t: TalkScene, at: int) -> void:
	while is_instance_valid(t) and t.index < at:
		if t._hold > 0.0:
			t._hold = 0.001
			await frames(2)
		else:
			t._typed = 999.0
			t.advance()

func restored(g: Array, cam: Camera3D, label: String) -> void:
	var hub: Node = g[0]
	var hud: FakeHud = g[1]
	var p := hub.player as Player
	check(not get_tree().paused, label + ": world still paused")
	check(not get_viewport().disable_3d, label + ": 3D view still off")
	check(talk() == null and film_in(hub) == null, label + ": a scene is still up")
	check(get_viewport().get_camera_3d() == cam, label + ": game camera not back")
	check(hud.visible and (hub.hub_ui as CanvasLayer).visible, label + ": HUD hidden")
	check(hud.pushed.size() == 2 and hud.popped == hud.pushed, label + ": HUD pushed %d popped %d" % [hud.pushed.size(), hud.popped.size()])
	check(Music.me._film_id == "" and not Music.me._scene_active and is_zero_approx(Music.me._duck) and Music.me.track == hub.town_id, label + ": music '%s' duck %.1f" % [Music.me.track, Music.me._duck])
	var w: Node3D = p.visual.weapon_node
	check(w == null or w.visible, label + ": weapon still put away")
	check(String(p.visual.anim.current_animation).find("Crouch") < 0, label + ": Dexter left crouching (%s)" % p.visual.anim.current_animation)
	var from := p.global_position
	Input.action_press("move_back")
	for i in 30:
		await get_tree().physics_frame
	Input.action_release("move_back")
	check(p.global_position.distance_to(from) > 0.3, label + ": cannot move (%.2f m)" % p.global_position.distance_to(from))

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.persist = false
	TalkScene.fast = false
	var g := await new_game()
	var mem := film_in(g[0])
	check(mem != null, "New Game starts the prologue")
	if mem == null:
		finish()
		return
	var starts: Array = mem._starts.duplicate()
	var duration := mem.duration_s
	var wake: Array = Scenes.of("wake")
	var cuts: Array = []                  # every line and pause of the wake scene
	for i in wake.size():
		if wake[i][0] != "@" or String(wake[i][1]).begins_with("hold"):
			cuts.append(i)
	var wake_s := 0.0
	for l in wake:
		if l[0] != "@":
			wake_s += 0.74 + String(l[1]).length() * 0.046
		elif String(l[1]).begins_with("hold "):
			wake_s += float(String(l[1]).trim_prefix("hold "))
	print("TIMING prologue %.2f s, captions at %s" % [duration, starts.map(func(v: float) -> String: return "%.2f" % v)])
	print("TIMING wake %.2f s, control after %.2f s plus the wipe" % [wake_s, duration + wake_s])
	await drop(g)

	# --- the film: skipped at the start, at every cut and in the last fade, with W and a finger held ---
	var film_cuts: Array = [MemoryPlayer.SKIP_GUARD_S + 0.05]
	for s in starts:
		film_cuts.append(float(s) + 0.05)
	film_cuts.append(duration - 0.4)
	for at: float in film_cuts:
		var label := "film %.2f" % at
		g = await new_game()
		mem = film_in(g[0])
		var cam: Camera3D = g[0].rig.find_children("*", "Camera3D", true, false)[0]
		(g[0].player as Player).visual.weapon_node.visible = true
		var ends: Array = []
		mem.finished.connect(func(s: bool) -> void: ends.append(s))
		mem.t = at
		mem._update()
		key(KEY_W, true)
		finger(1, Vector2(200, 300), true)
		key(KEY_ESCAPE, true)
		await frames(1)
		key(KEY_ESCAPE, false)
		await frames(1)
		check(ends.is_empty() and talk() == null, label + ": ended while input was still held")
		key(KEY_W, false)
		finger(1, Vector2(200, 300), false)
		await frames(2)
		check(ends == [true], label + ": film ended %s" % [ends])
		var t := talk()
		check(t != null and t.index <= 3, label + ": wake scene does not follow from its start")
		if t != null:
			var done := [0]
			t.finished.connect(func() -> void: done[0] += 1)
			key(KEY_ESCAPE, true)
			check(done[0] == 0, label + ": wake skipped on the press")
			key(KEY_ESCAPE, false)
			await frames(3)
			check(done[0] == 1, label + ": wake ended %d times" % done[0])
		await restored(g, cam, label)
		await drop(g)

	# --- the wake scene: skipped at every line and pause, by key or by a second finger on SKIP ---
	for n in cuts.size():
		var label := "wake cue %d" % cuts[n]
		g = await new_game()
		mem = film_in(g[0])
		var cam: Camera3D = g[0].rig.find_children("*", "Camera3D", true, false)[0]
		(g[0].player as Player).visual.weapon_node.visible = true
		mem.t = mem.duration_s
		await frames(3)
		var t := talk()
		check(t != null, label + ": no wake scene")
		if t != null:
			var done := [0]
			t.finished.connect(func() -> void: done[0] += 1)
			await wake_to(t, cuts[n])
			check(t.index == cuts[n], label + ": at %d" % t.index)
			key(KEY_W, true)
			finger(0, Vector2(200, 300), true)
			if n % 2 == 0:
				key(KEY_ESCAPE, true)
				key(KEY_ESCAPE, false)
			else:
				var at := t._skip.get_global_rect().get_center()
				finger(1, at, true)
				finger(1, at, false)
			await frames(3)
			key(KEY_W, false)
			finger(0, Vector2(200, 300), false)
			check(done[0] == 1, label + ": ended %d times" % done[0])
		await restored(g, cam, label)
		await drop(g)
	finish()

func finish() -> void:
	TalkScene.fast = true
	print("SIM PASS s10 opening" if fails.is_empty() else "SIM FAIL s10 opening: %d problems" % fails.size())
	get_tree().quit(0 if fails.is_empty() else 1)
