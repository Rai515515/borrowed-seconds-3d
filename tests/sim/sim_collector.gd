extends Node
## The Collector's rules. godot --headless --fixed-fps 60 res://tests/sim/sim_collector.tscn
var fails := 0
var m: Node
var mc: MissionController
var player: Player
var boss: Collector

func check(ok: bool, msg: String) -> void:
	print("  ok   " if ok else "  FAIL ", msg)
	if not ok:
		fails += 1

func step(n: int = 1) -> void:
	for i in n:
		await get_tree().physics_frame

func hit(dmg: float, move_id: StringName = &"ground_1", launch: float = 0.0) -> bool:
	var i := HitInfo.new()
	i.damage = dmg
	i.move_id = move_id
	i.source = player
	i.hitstop_s = 0.0
	i.launch_height = launch
	return boss.receive_hit(i)

func park() -> void:
	boss.attack_cooldown = 99.0
	boss.forced_attack = ""

func _ready() -> void:
	TalkScene.fast = true      # said here, never left to the display: headless and graphical runs must match
	m = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	mc = m.get_node("MissionController")
	player = m.get_node("Player")
	player.input.simulated = true
	await step(20)
	mc.boss_phases = 3        # his full fight (Mission 4); Mission 1 uses two phases and less HP, checked at the end
	mc.boss_hp_mult = 1.0
	mc.spawner.waves = mc.spawner.waves.duplicate()
	mc.spawner.waves.dmg_mult = 1.0
	mc.current_arena = 2
	mc.next_arena = 9
	player.global_position = Vector3(0, 0.1, -72)
	mc.story.start_boss()
	boss = mc.story.boss
	park()
	await step(90)
	check(boss.health.current == 750.0 and boss.phase == 1, "750 HP, phase 1")
	hit(14.0, &"launcher", 2.6)
	await step(10)
	check(boss.is_on_floor(), "cannot be launched before stagger")
	hit(120.0)
	check(boss.state_name == &"stagger", "full meter -> stagger")
	var hp := boss.health.current
	hit(14.0, &"launcher", 2.6)
	await step(10)
	check(not boss.is_on_floor(), "  staggered: launchable")
	check(absf((hp - boss.health.current) - 17.5) < 0.1, "  and takes 1.25x damage")
	await step(220)
	park()
	hit(boss.health.current - boss.health.max_health * 0.65)
	check(boss.phase == 2 and boss.state_name == &"roar", "phase 2 at 66 %")
	check(not hit(50.0), "  invulnerable during the roar")
	await step(100)
	park()
	player.health.heal_full()
	player.global_position = Vector3(0, 0.1, -72)
	player.snap_face(Vector3(0, 0, -1))
	TimeDebt.seconds = 10.0
	await step(5)
	boss.start_attack_named("blink")
	await step(2)
	check(boss.last_blink_behind < -0.5, "Blink Cut appears behind the player (dot %.2f)" % boss.last_blink_behind)
	await step(50)
	check(player.health.current == 100.0 - boss._moves["blink"].damage, "  and hits if you stay (hp %.0f)" % player.health.current)
	check(TimeDebt.seconds == 9.0, "  stealing 1 Second")
	hit(boss.health.current - boss.health.max_health * 0.32)
	check(boss.phase == 3, "phase 3 at 33 %")
	await step(100)
	park()
	# Midnight: a dark wedge is safe, a lit one is not
	for safe in [true, false]:
		player.health.heal_full()
		player.change_state(&"idle")
		player.velocity = Vector3.ZERO
		boss.start_attack_named("midnight")
		await step(2)
		var pick := -1
		for i in 12:
			if boss.wedges.has(i) != safe:
				pick = i
				break
		var a := (pick + 0.5) * TAU / 12.0
		player.global_position = boss.global_position + Vector3(-sin(a), 0, -cos(a)) * 6.0
		player.velocity = Vector3.ZERO
		await step(200)
		var lost := 100.0 - player.health.current
		check((lost == 0.0) == safe, "Midnight %s wedge: lost %d" % ["dark" if safe else "lit", lost])
		park()
	await step(60)
	# dying restarts the boss fight only
	player.health.damage(1000.0)
	await step(150)
	boss = mc.story.boss
	check(boss.health.current == 750.0 and mc.story.boss_active and TimeDebt.seconds == 5.0, "death restarts the boss fight at full HP with 5 Seconds")
	mc.boss_phases = 2
	mc.boss_hp_mult = 0.8
	player.health.damage(1000.0)
	await step(150)
	boss = mc.story.boss
	park()
	await step(90)
	check(boss.health.max_health == 600.0, "Mission 1: 600 HP")
	hit(boss.health.current - 100.0)
	await step(120)
	hit(1.0)
	check(boss.phase == 2, "Mission 1: never reaches the third phase")
	park()
	await step(90)
	boss.debug_kill()
	await step(60)
	check(mc.story.boss_beaten and mc.state == &"final_clear", "his death opens the way to the pawn shop")
	player.global_position = (mc.level.get_node("mission_end") as Node3D).global_position + Vector3(0, 0.1, 0)
	await step(10)
	check(mc.state == &"done", "  and the mission ends")
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
