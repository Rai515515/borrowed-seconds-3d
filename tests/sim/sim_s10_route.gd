extends Node
## S10: the phone route. Only the touch buttons are pressed (no Lock, no stick direction, no purchased upgrade):
## LAUNCH (held) -> follow -> two air hits -> SLAM -> land. Also: one move per press, taps with jitter, interrupts.
## Run: godot --headless --fixed-fps 60 res://tests/sim/sim_s10_route.tscn
const TC := preload("res://ui/touch/touch_controls.gd")
var fails := 0
var player: Player
var tc: Node
var arena: Node
var moves: Array[StringName] = []

func check(ok: bool, msg: String) -> void:
	if ok:
		print("  ok   ", msg)
	else:
		fails += 1
		print("  FAIL ", msg)

func step(n: int = 1) -> void:
	for i in n:
		await get_tree().physics_frame

func touch(i: int, id: String, down: bool, canceled: bool = false, jitter := Vector2.ZERO) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = i
	ev.position = (tc.rects[id]["c"] as Vector2) + jitter
	ev.pressed = down
	ev.canceled = canceled
	tc._input(ev)

func tap(id: String, jitter := Vector2.ZERO) -> void:
	touch(1, id, true, false, jitter)
	await step(3)
	touch(1, id, false, false, jitter)

func wait_until(cond: Callable, n: int) -> bool:
	for i in n:
		if cond.call():
			return true
		await step()
	return cond.call()

func clocker() -> Clocker:
	return get_tree().get_first_node_in_group("clockers") as Clocker

func setup(enemy_dist: float) -> Clocker:
	if arena != null:
		arena.queue_free()
		await step(3)
	arena = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(arena)
	await step(8)
	player = arena.get_node("Player")
	tc = player.get_node("TouchControls")
	player.global_position = (arena.get_node("NavRegion/Level/arena_01_zone") as Node3D).global_position * Vector3(1, 0, 1) + Vector3(0, 0.05, 0)
	var ok := await wait_until(func() -> bool: return clocker() != null, 240)
	check(ok, "the first wave arrives")
	await step(40)
	var foes := get_tree().get_nodes_in_group("clockers")
	var e := foes[0] as Clocker
	for other in foes:
		if other != e:
			other.queue_free()
	await step(2)
	e.warp_left = 0.0
	e.attack_cooldown = 99.0
	player.health.heal_full()
	player.velocity = Vector3.ZERO
	e.global_position = player.global_position + Vector3(0, 0, -enemy_dist)
	player.change_state(&"idle")
	player.snap_face(Vector3(0, 0, -1))
	await step(3)
	return e

func _ready() -> void:
	Save.persist = false
	Save.reset()
	TouchSettings.reset()
	TC.force = true
	TC.dpi_override = 270.0
	await get_tree().process_frame

	print("A: launch -> follow -> air, air -> slam, buttons only")
	var e := await setup(2.0)
	check(player.owns("rewind_step") == false and player.lock_target == null, "clean save, nothing locked")
	check(tc.rects.has("special") and not tc.rects.has("lock_on"), "LAUNCH is on screen without opening MORE")
	player.state_changed.connect(func(s: StringName) -> void:
		if s == &"attack":
			moves.append(player.current_move_id))
	var hp0 := e.health.current
	touch(1, "special", true)
	var up := await wait_until(func() -> bool: return not player.is_on_floor() and not e.is_on_floor(), 60)
	touch(1, "special", false)
	check(moves == ([&"launcher"] as Array[StringName]), "one press gave exactly one launcher: %s" % [moves])
	check(up, "holding LAUNCH follows him up")
	check(player.juggle_target == e, "the launched enemy is the kept target")
	var hp1 := e.health.current
	check(hp1 < hp0, "the launcher connected")
	await step(8)
	await tap("attack")
	await wait_until(func() -> bool: return e.health.current < hp1, 30)
	var hp2 := e.health.current
	check(hp2 < hp1, "first air hit connected")
	await step(10)
	await tap("attack")
	await wait_until(func() -> bool: return e.health.current < hp2, 30)
	var hp3 := e.health.current
	check(hp3 < hp2, "second air hit connected")
	await step(10)
	check(player.special_kind() == &"slam", "the button reads SLAM in the air")
	await tap("special")
	await wait_until(func() -> bool: return player.is_on_floor() and player.state_name in [&"idle", &"run"], 150)
	check(moves == ([&"launcher", &"air_1", &"air_2", &"helm_breaker"] as Array[StringName]), "route order: %s" % [moves])
	check(e.health.current < hp3 or not e.is_alive(), "the slam connected (hp %.0f -> %.0f)" % [hp3, e.health.current])
	check(player.is_on_floor(), "he lands and recovers")
	check(not Input.is_action_pressed("attack") and not player.special_held, "nothing left held")

	print("B: 20 taps with jitter, one move per tap")
	e = await setup(8.0)
	var count := [0]
	player.state_changed.connect(func(s: StringName) -> void:
		if s == &"attack":
			count[0] += 1)
	var wrong := 0
	var rb: float = tc.rects["attack"]["r"]
	for i in 20:
		var j := Vector2.from_angle(i * 1.7) * rb * 0.4
		await tap("attack", j)
		await wait_until(func() -> bool: return player.state_name in [&"idle", &"run"], 120)
		if player.current_move_id != &"ground_1":
			wrong += 1
		await step(60)
	check(count[0] == 20 and wrong == 0, "20 taps -> %d moves, %d unintended" % [count[0], wrong])

	print("C: 20 presses of LAUNCH, one launcher each")
	count[0] = 0
	wrong = 0
	var rs: float = tc.rects["special"]["r"]
	for i in 20:
		player.change_state(&"idle")
		await tap("special", Vector2.from_angle(i * 2.3) * rs * 0.4)
		await wait_until(func() -> bool: return player.state_name in [&"idle", &"run"], 120)
		if player.current_move_id != &"launcher":
			wrong += 1
		await step(60)
	check(count[0] == 20 and wrong == 0, "20 presses -> %d moves, %d unintended" % [count[0], wrong])

	print("D: interrupts leave nothing held")
	touch(1, "special", true)
	touch(1, "special", false, true)
	check(not player.special_held, "cancelled touch releases LAUNCH")
	touch(1, "special", true)
	tc.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not player.special_held, "focus loss releases LAUNCH")
	touch(1, "special", true)
	get_tree().paused = true
	for i in 3:
		await get_tree().process_frame
	check(not player.special_held, "pause releases LAUNCH")
	get_tree().paused = false

	print("E: a brute that shrugs it off, and pause during a press")
	e = await setup(2.0)
	e.make_elite()
	await step(2)
	check(not player.special_ready(), "button is dim on an elite")
	touch(1, "special", true)
	var peak := 0.0
	for i in 60:
		await step()
		peak = maxf(peak, player.global_position.y)
	touch(1, "special", false)
	check(peak < 0.3 and not player.followed_once, "he does not jump up alone (peak %.2f)" % peak)
	e = await setup(8.0)
	count[0] = 0
	player.state_changed.connect(func(s: StringName) -> void:
		if s == &"attack":
			count[0] += 1)
	touch(1, "special", true)
	get_tree().paused = true
	for i in 20:
		await get_tree().process_frame
	get_tree().paused = false
	await step(30)
	check(count[0] == 0, "a press made as the game pauses does not fire later")

	print("F: 20 SLAM presses, one slam each")
	e = await setup(8.0)
	var slams := [0]
	player.state_changed.connect(func(s: StringName) -> void:
		if s == &"attack" and player.current_move_id == &"helm_breaker":
			slams[0] += 1)
	for i in 20:
		await tap("jump")
		await step(12)
		await tap("special", Vector2.from_angle(i * 2.3) * rs * 0.4)
		await wait_until(func() -> bool: return player.is_on_floor() and player.state_name in [&"idle", &"run"], 150)
		await step(30)
	check(slams[0] == 20, "20 presses -> %d slams" % slams[0])

	print("SIM ", "PASS S10 route" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails else 0)
