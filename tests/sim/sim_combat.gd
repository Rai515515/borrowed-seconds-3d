extends Node
## Scripted combat check (run: godot --headless --fixed-fps 60 res://tests/sim/sim_combat.tscn).
## A: launcher (hold to follow) -> air string x3 keeps a dummy airborne >= 2 s with the expected hit count.
## B: dodge right as the dummy's swing lands -> perfect dodge (no damage, 0.5x world slow-mo, back to 1.0).
const ARENA := "res://levels/test/arena_m1.tscn"
var arena: Node
var player: Player
var dummy: Dummy
var fails := 0
var frame := 0
var perfect_events := 0
var verbose := OS.get_cmdline_user_args().has("--verbose")

func check(ok: bool, msg: String) -> void:
	if ok:
		print("  ok   ", msg)
	else:
		fails += 1
		print("  FAIL ", msg)

func step(n: int = 1) -> void:
	for i in n:
		await get_tree().physics_frame
		frame += 1

func wait_until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await step()
	return cond.call()

func load_arena() -> void:
	if arena != null:
		arena.queue_free()
		await step(2)
	arena = (load(ARENA) as PackedScene).instantiate()
	add_child(arena)
	await step(3)
	player = arena.get_node("Player")
	player.input.simulated = true
	dummy = arena.get_node("Dummy1")
	for c in arena.get_children():
		if c is Dummy:
			c.auto_swing = false
	player.global_position = Vector3(0, 0.05, 0)
	player.snap_face(Vector3(0, 0, -1))
	dummy.global_position = Vector3(0, 0.05, -1.6)
	dummy.spawn_pos = dummy.global_position
	await step(10)

func _ready() -> void:
	Events.perfect_dodge.connect(func() -> void: perfect_events += 1)
	await run()
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)

func run() -> void:
	print("A: launcher -> air string x3")
	await load_arena()
	player.input.tap(&"lock_on")
	await step(3)
	check(player.lock_target == dummy, "lock-on picks the dummy")
	player.input.sim_move = Vector2(0, 1) # "back" relative to the target
	player.input.press(&"attack")
	var launched := await wait_until(func() -> bool: return player.current_move_id == &"launcher", 30)
	check(launched, "launcher started (lock + back + attack)")
	player.input.sim_move = Vector2.ZERO # keep Attack held -> follows the enemy up
	var airborne := await wait_until(func() -> bool: return not dummy.is_on_floor(), 60)
	check(airborne, "dummy was launched off the floor")
	var followed := await wait_until(func() -> bool: return not player.is_on_floor(), 40)
	check(followed, "player jumped up with it (hold to follow)")
	player.input.release(&"attack")
	var peak_air := 0.0
	var air_taps := 0
	var tap_cd := 0
	var min_dy := 99.0
	for i in 400:
		await step()
		peak_air = maxf(peak_air, dummy.air_time)
		if verbose and i % 6 == 0:
			print("   f%d p=%s/%s y=%.2f d.y=%.2f d.hits=%d air=%.2f" % [i, player.state_name, player.current_move_id, player.global_position.y, dummy.global_position.y, dummy.hits_taken, dummy.air_time])
		tap_cd -= 1
		var in_air_phase := not player.is_on_floor() and dummy.state == Dummy.S.AIR
		if in_air_phase and tap_cd <= 0 and air_taps < 3:
			var want_hits := 1 + air_taps
			if dummy.hits_taken == want_hits: # previous swing connected (or first air tap)
				player.input.tap(&"attack")
				air_taps += 1
				tap_cd = 14
		if dummy.state == Dummy.S.KNOCKDOWN:
			break
	check(dummy.hits_taken == 4, "dummy took 4 hits (launcher + 3 air), got %d" % dummy.hits_taken)
	check(player.hits_landed == 4, "player registered 4 hits (one per swing per target), got %d" % player.hits_landed)
	check(peak_air >= 2.0, "dummy stayed airborne >= 2.0 s (peak %.2f s)" % peak_air)
	check(dummy.state == Dummy.S.KNOCKDOWN or dummy.state == Dummy.S.GETUP, "dummy ended in knockdown, state=%d" % dummy.state)
	print("B: perfect dodge")
	await load_arena()
	dummy.auto_swing = true
	dummy.swing_timer = 0.3
	player.global_position = Vector3(0, 0.05, -0.2) # 1.4 m from the dummy: inside its swing
	await step(2)
	var hp0 := player.health.current
	var ok := await wait_until(func() -> bool: return dummy.state == Dummy.S.TELEGRAPH and dummy.st >= 0.5, 120)
	check(ok, "dummy telegraphs (red glow) before swinging")
	player.input.sim_move = Vector2(1, 0) # sidestep roll
	player.input.tap(&"dodge")
	await step(1)
	player.input.sim_move = Vector2.ZERO
	await wait_until(func() -> bool: return perfect_events > 0, 60)
	check(perfect_events == 1, "perfect dodge fired once (got %d)" % perfect_events)
	check(is_equal_approx(TimeDebt.world_scale, 0.5), "world slowed to 0.5x (got %.2f)" % TimeDebt.world_scale)
	check(is_equal_approx(player.health.current, hp0), "no damage taken")
	await step(75)
	check(is_equal_approx(TimeDebt.world_scale, 1.0), "slow-mo ended after ~1 s (got %.2f)" % TimeDebt.world_scale)
	# late dodge: stand still and take the next swing on the chin
	await wait_until(func() -> bool: return dummy.state == Dummy.S.IDLE and player.state_name == &"idle", 240)
	player.global_position = Vector3(0, 0.05, -0.2)
	dummy.swing_timer = 0.1
	await wait_until(func() -> bool: return dummy.state == Dummy.S.RECOVER, 240)
	check(player.health.current < hp0 or player.state_name != &"idle", "standing still gets hit (damage or hitstun)")
