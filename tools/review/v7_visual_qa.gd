extends Node
## Rendered smoke QA. Unlike headless checks these capture real viewport buffers.
## Run with a graphical DisplayServer (e.g. software OpenGL) and an isolated save.
## The title button routes through production Wipe to the hub and real prologue.
## Mission 1 then opens by scene path so we can deterministically exercise controls.
const TC := preload("res://ui/touch/touch_controls.gd")
var out: String
var failures: Array[String] = []
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	out = OS.get_environment("V7_QA_OUT")
	if DisplayServer.get_name() == "headless" or out.is_empty():
		push_error("Visual QA requires a real renderer and V7_QA_OUT")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out)
	call_deferred("run")

func check(ok: bool, description: String) -> void:
	print("VISUAL ", "OK " if ok else "FAIL ", description)
	if not ok: failures.append(description)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func shot(id: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	check(not img.is_empty(), id + " framebuffer")
	if not img.is_empty():
		check(img.save_png(out.path_join(id + ".png")) == OK, id + " PNG saved")

func key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(2)
	ev.pressed = false
	Input.parse_input_event(ev)
	await frames(2)

func open(path: String) -> void:
	var tree := get_tree()
	tree.paused = false
	check(tree.change_scene_to_file(path) == OK, path + " scene opened")
	await tree.scene_changed
	await frames(4)

func touch(index: int, at: Vector2, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = at
	ev.pressed = down
	get_viewport().push_input(ev, true)

func drag(index: int, at: Vector2, rel: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = at
	ev.relative = rel
	get_viewport().push_input(ev, true)

func run() -> void:
	Save.persist = false
	Save.reset()
	TC.force = true
	TC.dpi_override = 270.0
	# Keep this observer alive while the production current_scene changes.
	get_tree().current_scene = null
	if OS.get_environment("V7_QA_PERFORMANCE") == "1":
		GraphicsQuality.set_mode(GraphicsQuality.PERFORMANCE)
	if OS.get_environment("V7_QA_PART") != "mission":
		await opening()
	if OS.get_environment("V7_QA_PART") != "opening":
		await mission_controls()
	print("VISUAL ", "PASS" if failures.is_empty() else "FAIL (%d)" % failures.size(), " screenshots=", out)
	get_tree().quit(0 if failures.is_empty() else 1)

func opening() -> void:
	await open("res://ui/title/title.tscn")
	await shot("01_title")
	# Real keyboard accept on the production first focused button.
	await key(KEY_ENTER)
	for i in 120:
		if get_tree().current_scene != null and get_tree().current_scene.scene_file_path.contains("hub.tscn"):
			break
		await frames(1)
	var hub := get_tree().current_scene
	check(hub != null and hub.scene_file_path.contains("hub.tscn"), "Title accept reaches Night Market")
	if hub != null and hub.scene_file_path.contains("hub.tscn"):
		# The title's Wipe stays on its root canvas during the first 0.42s
		# after scene_changed. Do not mistake it for part of a cinematic.
		for i in 120:
			var active := false
			for n in get_tree().root.get_children():
				if n is Wipe: active = true
			if not active: break
			await frames(1)
		var mem: MemoryPlayer
		for n in hub.get_children():
			if n is MemoryPlayer: mem = n
		check(mem != null and mem.running, "actual first visit starts prologue")
		if mem != null:
			# Representative production beat, not a synthetic still or a whole playthrough.
			mem.t = mem._starts[1] + 0.5
			mem._update()
			await frames(3)
			await shot("02_prologue")
			if OS.get_environment("V7_QA_DETAIL") == "1":
				mem.t = mem._starts[3] + 0.5
				mem._update()
				await frames(3)
				await shot("03_prologue_detail")
			await key(KEY_ESCAPE)
			await frames(5)
			check(not is_instance_valid(mem), "prologue can be skipped by real key")
func mission_controls() -> void:
	await open("res://levels/missions/mission_01.tscn")
	var mission := get_tree().current_scene
	var player := mission.get_node("Player") as Player
	var rig := get_tree().get_first_node_in_group("camera_rig") as CameraRig
	var tc := player.get_node_or_null("TouchControls")
	check(tc != null and tc.shown, "mission HUD and touch controls active")
	await shot("04_mission_controls")
	if tc != null:
		var viewport_size := get_viewport().get_visible_rect().size
		var stick := viewport_size * Vector2(0.17, 0.69)
		var cam := viewport_size * Vector2(0.68, 0.23)
		var before := player.global_position
		var yaw := rig.yaw
		touch(11, stick, true)
		touch(22, cam, true)
		drag(11, stick - Vector2(0, 110), Vector2(0, -110))
		drag(22, cam + Vector2(45, 0), Vector2(1700, -600))
		await frames(5)
		check(Input.is_action_pressed("move_forward") and absf(rig.yaw - yaw) > 0.01, "two viewport-routed contacts move and look")
		check(player.global_position.distance_to(before) > 0.15, "hero translates under touch movement")
		await shot("05_move_and_look")
		touch(11, stick, false)
		touch(22, cam, false)
		await frames(2)
		check(not Input.is_action_pressed("move_forward") and not tc.is_camera_dragging(), "both contacts cleanly release")
		var pause: Vector2 = tc.rects["pause"]["c"]
		# btn positions are already viewport-local, even at a smaller render
		# window. push_input(..., true) applies the normal GUI/event pipeline
		# without scaling them a second time.
		touch(23, pause, true)
		await frames(2)
		touch(23, pause, false)
		await frames(2)
		check(get_tree().paused, "real Pause touch opens menu")
		await shot("06_pause")
