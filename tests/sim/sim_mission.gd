extends Node
## (b) Mission flow sim: enter each arena zone -> its gates close and a wave spawns -> kill each wave through
## Clocker.debug_kill() -> the exit gate opens; counts/caps; mission end; death restart.
## Run: godot --headless --fixed-fps 60 res://tests/sim/sim_mission.tscn
var m: Node
var mc: MissionController
var sp: WaveSpawner
var player: Player
var fails := 0
var wave_log: Array = []   # [arena, wave, count, alive_at_start]

func check(ok: bool, msg: String) -> void:
	if ok:
		print("  ok   ", msg)
	else:
		fails += 1
		print("  FAIL ", msg)

func step(n: int = 1) -> void:
	for i in n:
		await get_tree().physics_frame

func wait_until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await step()
	return cond.call()

func zone_center(i: int) -> Vector3:
	return (mc.level.get_node("arena_%02d_zone" % (i + 1)) as Node3D).global_position

func gate_solid(i: int) -> bool:
	return ((mc.gates[i] as Node3D).get_child(0) as StaticBody3D).collision_layer & CombatConsts.L_WORLD != 0

func _ready() -> void:
	TalkScene.fast = true      # said here, never left to the display: headless and graphical runs must match
	await run()
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)

func kill_arena(arena: int, waves: int) -> void:
	for w in waves:
		var ok := await wait_until(func() -> bool: return sp.arena == arena and sp.wave == w and not sp.alive.is_empty(), 600)
		check(ok, "arena %d wave %d spawned" % [arena + 1, w + 1])
		check(sp.alive.size() == sp.waves.enemies_in(arena, w), "  wave size %d (got %d alive)" % [sp.waves.enemies_in(arena, w), sp.alive.size()])
		await step(40) # let them finish the warp-in flash (they cannot be hurt during it)
		sp.debug_kill_all()
		await step(5)

func run() -> void:
	m = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	await step(5)
	mc = m.get_node("MissionController")
	sp = m.get_node("WaveSpawner")
	player = m.get_node("Player")
	sp.wave_started.connect(func(a: int, w: int, c: int) -> void: wave_log.append([a, w, c, sp.alive.size()]))
	await step(60)
	check(mc.is_gate_open(1), "start: gate_01 opened")
	check(mc.state == &"between", "start: waiting for the player (state %s)" % mc.state)
	check(sp.alive.is_empty(), "start: no enemies yet")
	print("A1: enter arena 1")
	player.global_position = zone_center(0) + Vector3(0, 0.1, 0)
	await step(5)
	check(mc.state == &"arena", "entering arena_01_zone starts the arena")
	check(not mc.is_gate_open(1) and gate_solid(1), "gate_01 is closed and solid")
	check(not mc.is_gate_open(2) and gate_solid(2), "gate_02 is closed and solid")
	var ok := await wait_until(func() -> bool: return not sp.alive.is_empty(), 120)
	check(ok, "a wave spawned")
	var far := 0
	for c in sp.alive:
		if Vector2(c.global_position.x - player.global_position.x, c.global_position.z - player.global_position.z).length() > 6.0:
			far += 1
	check(far >= sp.alive.size() - 1, "spawns prefer markers > 6 m from the player (%d of %d)" % [far, sp.alive.size()])
	await kill_arena(0, 2)
	ok = await wait_until(func() -> bool: return mc.is_gate_open(2), 400)
	check(ok, "all waves dead -> gate_02 opens")
	await step(60)
	check(not gate_solid(2), "gate_02 collision is off once it is open")
	check(mc.is_gate_open(3), "gate_03 (next arena's entry) opens with it")
	print("A2")
	player.global_position = zone_center(1) + Vector3(0, 0.1, 0)
	await step(5)
	check(mc.state == &"arena" and mc.current_arena == 1, "arena 2 started")
	check(not mc.is_gate_open(3) and not mc.is_gate_open(4), "gate_03 and gate_04 closed")
	await step(30)
	check(sp.hold_left > 0.0, "arena 2 is a hold timer (%.0f s left)" % sp.hold_left)
	var saw_bailiff := false
	for i in 4200:
		await step()
		player.health.heal_full()
		for e in sp.alive:
			saw_bailiff = saw_bailiff or e.data.id == StringName(sp.waves.hold_elite)
		if sp.hold_left < 0.0:
			break
	check(saw_bailiff, "the special enemy joins the hold")
	check(sp.alive.is_empty(), "enemies warp out when the timer ends")
	ok = await wait_until(func() -> bool: return mc.is_gate_open(4), 400)
	check(ok, "arena 2 clear -> gate_04 opens")
	print("A3")
	player.global_position = zone_center(2) + Vector3(0, 0.1, 0)
	await step(5)
	check(mc.state == &"arena" and mc.current_arena == 2, "arena 3 started")
	check(not mc.is_gate_open(5), "gate_05 closed")
	await kill_arena(2, 2)
	ok = await wait_until(func() -> bool: return mc.story.boss != null, 400)
	check(ok and mc.story.boss_active, "after the arena 3 waves the Collector arrives")
	await step(90)
	mc.story.boss.debug_kill()
	ok = await wait_until(func() -> bool: return mc.state == &"final_clear", 400)
	check(ok, "arena 3 clear -> final_clear (go to the pawn shop)")
	var counts: Array = []
	var cap_ok := true
	for e in wave_log:
		counts.append(e[2])
		if int(e[3]) > 8:
			cap_ok = false
	check(counts == [3, 4, 0, 4, 3], "wave sizes 3,4 / hold / 4,3 (got %s)" % str(counts))
	check(cap_ok and sp.peak_alive <= 8, "never more than 8 alive (peak %d)" % sp.peak_alive)
	print("End")
	StyleMeter.add_hit(&"launcher", 300.0)
	player.global_position = (mc.level.get_node("mission_end") as Node3D).global_position + Vector3(0, 0.1, 0)
	await step(8)
	check(mc.state == &"done", "touching mission_end after arena 3 shows the clear screen")
	check((m.get_node("Hud") as Hud).clear_panel.visible, "MISSION CLEAR panel visible")
	check(mc.stats.has("time") and mc.stats.has("rank") and mc.stats.has("damage"), "stats: %s" % str(mc.stats))
	print("Death restart")
	m.queue_free()
	await step(3)
	m = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	await step(5)
	mc = m.get_node("MissionController")
	sp = m.get_node("WaveSpawner")
	player = m.get_node("Player")
	await step(60)
	player.global_position = zone_center(0) + Vector3(0, 0.1, 0)
	await wait_until(func() -> bool: return not sp.alive.is_empty(), 120)
	await step(20)
	sp.debug_kill_all()
	await wait_until(func() -> bool: return sp.wave == 1 and sp.alive.size() == 4, 400)
	await step(20)
	player.health.damage(1000.0)
	await step(5)
	check(player.state_name == &"dead", "player dies")
	ok = await wait_until(func() -> bool: return player.state_name == &"idle", 240)
	check(ok, "respawns after ~2 s")
	check(is_equal_approx(player.health.current, player.health.max_health), "full health on respawn")
	check(player.global_position.z > 2.0 and player.global_position.z < 5.0, "respawn at the arena entry (z %.1f)" % player.global_position.z)
	check(not mc.is_gate_open(1) and not mc.is_gate_open(2), "gates stay locked")
	await step(5)
	check(sp.alive.is_empty(), "enemies cleared on respawn")
	ok = await wait_until(func() -> bool: return sp.alive.size() == 4, 240)
	check(ok and sp.wave == 1, "checkpoint per wave: wave 2 restarts (4 enemies)")
