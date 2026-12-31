extends Node
## Missions 2-5 and Overtime, start to finish without fighting: node names, floors under every marker, a walkable path from
## the start through every arena to the end, relays / pods holding the gate, Gauntlets + Rewind Dash, time gates, caches,
## walls that move with Debt, the Regent, the unmasking, the ending, unlock order.
## Run: godot --headless --fixed-fps 60 res://tests/sim/sim_missions.tscn   (and sim_missions_dialogue.tscn)
## sim_missions_dialogue.tscn turns this on: conversations really open and pause, and the test skips them.
@export var real_dialogue := false
var fails := 0
var max_lights := 14
var m: Node
var mc: MissionController
var player: Player

func check(ok: bool, msg: String) -> void:
	if not ok:
		fails += 1
		print("  FAIL ", msg)

## Conversations pause the game. With TalkScene.fast off (what a player gets) the test presses SKIP, as a player would.
var talks_skipped: Array[String] = []

func step(n: int = 1) -> void:
	for i in n:
		await get_tree().physics_frame
		skip_talk()

func skip_talk() -> void:
	var t := get_tree().get_first_node_in_group("talk_scene") as TalkScene
	if t != null and not t.done:
		talks_skipped.append(str(t.lines.size()))
		t.skip()

func wait_until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await step()
	return cond.call()

func load_mission(path: String) -> void:
	if m != null:
		m.queue_free()
		await step(3)
	get_tree().paused = false
	m = (load(path) as PackedScene).instantiate()
	add_child(m)
	await step(5)
	mc = m.get_node("MissionController")
	player = m.get_node("Player")
	player.input.simulated = true

func marker(n: String) -> Vector3:
	return (mc.level.get_node(n) as Node3D).global_position

func hit(t: MissionTarget, dmg: float = 999.0) -> void:
	var i := HitInfo.new()
	i.damage = dmg
	i.source = player
	t.receive_hit(i)

func on_floor(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p - Vector3(0, 0.6, 0), CombatConsts.L_WORLD)
	return not mc.level.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

## Shape of the level: markers on solid floor, one connected walk.
func check_level(id: int, arenas: int, spawns: Array) -> void:
	check(mc.arena_count == arenas and mc.gates.size() == 2 * arenas - 1, "M%d: %d arenas, %d gates" % [id, mc.arena_count, mc.gates.size()])
	check(mc.level.has_node("zone_sky"), "M%d: sky" % id)
	var lights := mc.level.get_children().filter(func(n: Node) -> bool: return String(n.name).begins_with("light_")).size()
	check(lights >= 9 and lights <= max_lights, "M%d: %d lights" % [id, lights])
	var lp := LevelPath.build(mc)
	var start := marker("spawn_player")
	for a in arenas:
		var ms := mc.spawner.markers_for(a)
		check(ms.size() >= spawns[a], "M%d arena %d: %d spawns" % [id, a + 1, ms.size()])
		var box := mc.zones[a]
		var half := ((box.get_child(0) as CollisionShape3D).shape as BoxShape3D).size * 0.5
		var gate := mc.gates[mc.entry_gate(a)] as Node3D
		for s in ms:
			check(on_floor(s.global_position), "M%d %s has a floor" % [id, s.name])
			check(absf(s.global_position.x - box.global_position.x) <= half.x + 0.8 and absf(s.global_position.z - box.global_position.z) <= half.z + 0.8, "M%d %s is inside its arena" % [id, s.name])
			check(s.global_position.distance_to(gate.global_position) > 5.0, "M%d %s is not on top of the gate" % [id, s.name])
			check(lp.reaches(start, s.global_position), "M%d %s can be walked to" % [id, s.name])
	check(lp.reaches(start, marker("mission_end")), "M%d: start to end is one walk" % id)
	for n in mc.level.get_children():
		if String(n.name).begins_with("relay_") or String(n.name).begins_with("pod_"):
			if not String(n.name).ends_with("_target"):
				check(lp.reaches(start, (n as Node3D).global_position, 2.2), "M%d %s can be walked to" % [id, n.name])
		if String(n.name).begins_with("cache_"):
			check(not lp.reaches(start, (n as Node3D).global_position), "M%d %s is behind a time gate or cracked wall" % [id, n.name])
	lp.free_rids()

## Clears the fights by force. `between` runs in every arena after its waves are over.
func run_arenas(id: int) -> void:
	for a in mc.arena_count:
		check(await wait_until(func() -> bool: return mc.is_gate_open(mc.entry_gate(a)), 200), "M%d arena %d opens" % [id, a + 1])
		player.global_position = mc.zones[a].global_position - Vector3(0, 1.4, 0)
		player.velocity = Vector3.ZERO
		check(await wait_until(func() -> bool: return mc.state == &"arena" and mc.current_arena == a, 30), "M%d arena %d starts" % [id, a + 1])
		var gy: float = mc._gate_y[mc.entry_gate(a)]
		check(player.spawn_transform.origin.y > gy - 0.3 and player.spawn_transform.origin.y < gy + 0.5, "M%d arena %d checkpoint on its floor" % [id, a + 1])
		for i in 9000:
			await step()
			player.health.heal_full()
			mc.spawner.debug_kill_all()
			if not mc.spawner.running:
				break
		check(not mc.spawner.running, "M%d arena %d waves end" % [id, a + 1])
		await step(3)
		while mc.pieces.pending(a) != null:
			check(mc.state == &"arena" and (mc.exit_gate(a) == 0 or not mc.is_gate_open(mc.exit_gate(a))), "M%d arena %d stays shut while the %s stands" % [id, a + 1, mc.pieces.pending(a).kind])
			hit(mc.pieces.pending(a))
			await step(3)

func finish(id: int) -> void:
	check(await wait_until(func() -> bool: return mc.state == &"final_clear", 600), "M%d final clear (state %s)" % [id, mc.state])
	# The exit waits for the post-boss conversation, which may also move him: walk back once it is over.
	check(await wait_until(func() -> bool: return not mc.story.aftermath_pending and talk_gone(), 300), "M%d aftermath ends" % id)
	player.global_position = marker("mission_end") + Vector3(0, 0.1, 0)
	await step(6)

func talk_gone() -> bool:
	return get_tree().get_first_node_in_group("talk_scene") == null

func dash(from: Vector3, dir: Vector3) -> void:
	player.global_position = from
	player.velocity = Vector3.ZERO
	player.change_state(&"idle")
	await step(3)
	player.snap_face(dir)
	player.change_state(&"dodge")
	(player.state as Object).set("dir", dir)
	await step(40)

func _ready() -> void:
	await run()
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)

func run() -> void:
	seed(3)
	TalkScene.fast = not real_dialogue      # said here, never left to the display: headless and graphical runs must match
	Save.reset()
	check(Save.model.unlocked(1) and not Save.model.unlocked(2), "only Mission 1 open on a fresh save")
	Save.model.borrowed = {"1": 20.0}
	check(Save.model.gift_open("D"), "hardly any borrowing opens the third way by itself")
	Save.model.borrowed = {}
	Save.model.record_clear("1", "B", 300.0)
	check(Save.model.unlocked(2) and not Save.model.unlocked(3), "clearing 1 opens 2")

	print("Mission 2")
	await load_mission("res://levels/missions/mission_02.tscn")
	check_level(2, 4, [6, 7, 7, 8])
	var gate := mc.pieces.gates[0]
	var g := gate.global_position
	await dash(g + Vector3(-1.6, 0.1, 0), Vector3(1, 0, 0))
	check(player.global_position.x < g.x, "time gate is solid without the Rewind Dash (%.1f)" % (player.global_position.x - g.x))
	player.global_transform = player.spawn_transform
	await run_arenas(2)
	check(mc.story.courier != null or mc.story.courier_done, "the Courier ran in Mission 2")
	await finish(2)
	check(mc.state == &"done" and Save.model.cleared("2") and Save.model.unlocked(3), "M2 saved, 3 open")

	print("Mission 3")
	await load_mission("res://levels/missions/mission_03.tscn")
	check_level(3, 4, [6, 7, 7, 8])
	await run_arenas(3)
	check(mc.pieces.freed.size() == 2, "both prisoners freed")
	check(player.owns("gauntlets") and player.owns("rewind_dash") and player.weapon == &"gauntlets", "Gauntlets and Rewind Dash by the last arena")
	check(player.plan_attack(null, 0.0).id == &"gaunt_1", "Gauntlet string starts")
	check(player.plan_attack(player.moves[&"gaunt_2"], 0.4).id == &"gaunt_3", "Gauntlet string reaches the third hit")
	player.set_weapon(&"blade")
	check(player.plan_attack(null, 0.0).id == &"ground_1", "blade string after switching back")
	await finish(3)
	gate = mc.pieces.gates[0]
	g = gate.global_position
	var chips := mc.loot.earned
	await dash(g + Vector3(-1.6, 0.1, 0), Vector3(1, 0, 0))
	check(gate.passed and player.global_position.x > g.x + 0.5, "Rewind Dash goes through (%.1f)" % (player.global_position.x - g.x))
	player.global_position = marker("cache_01") + Vector3(0.9, 0.1, 0)
	await step(4)
	check(mc.loot.earned == chips + SetPieces.CACHE_CHIPS and Save.model.talked("secret_m3_cache_01"), "cache pays once")

	print("Mission 4")
	await load_mission("res://levels/missions/mission_04.tscn")
	check_level(4, 5, [7, 7, 7, 7, 8])
	var w := mc.level.get_node("shift_wall_01") as Node3D
	var home := w.global_position
	TimeDebt.debt = 6.0
	await step(120)
	check(w.global_position.distance_to(marker("shift_wall_01_open")) < 0.05, "walls move at Debt 5")
	var lp := LevelPath.build(mc)
	check(lp.reaches(marker("spawn_player"), marker("mission_end")), "M4 still walkable with the walls moved")
	lp.free_rids()
	TimeDebt.debt = 0.0
	await step(120)
	check(w.global_position.distance_to(home) < 0.05, "and go back when it is paid")
	check(mc.pieces.walls.size() == 3, "three cracked walls")
	hit(mc.pieces.walls[0])
	await step(3)
	check(not mc.pieces.walls[0].is_alive(), "a cracked wall breaks")
	await run_arenas(4)
	check(await wait_until(func() -> bool: return mc.story.boss != null, 300), "the Collector is back")
	var collector_base: float = (load("res://data/enemies/collector.tres") as EnemyData).max_hp
	check(is_equal_approx(mc.story.boss.health.max_health, collector_base * 1.3) and mc.story.boss.health.max_health > collector_base, "M4 Collector preserves the tougher 1.3x multiplier after HP rebalance")
	await step(90)
	mc.story.boss.debug_kill()
	await finish(4)
	check(Save.model.cleared("4"), "M4 saved")

	print("Mission 5")
	for extra in [false, true]:
		if extra:
			for id in Campaign.ORDER:
				Save.model.best_rank[id] = "S"
		Save.model.borrowed = {"6": 200.0}      # far too much borrowed: only ranks can earn the extra scene
		await load_mission("res://levels/missions/mission_05.tscn")
		check(mc.arena_count == 1, "M5: one arena")
		player.global_position = marker("lift_centre") + Vector3(0, 0.1, 0)
		check(await wait_until(func() -> bool: return mc.pieces.lift_state == 2, 700), "the lift arrives")
		check(await wait_until(func() -> bool: return mc.story.boss != null, 200), "the Regent is waiting")
		check(mc.story.boss is Regent and absf(mc.story.boss.centre.y) < 0.5, "right boss, on the floor (%.2f)" % mc.story.boss.centre.y)
		var fr := mc.story.boss as Regent
		check(fr.masked and fr.visual.skeleton.has_node("Gear_DEF-head") and mc.hud.boss_name.text == "THE REGENT", "he wears the mask and only his title")
		if not extra:
			await pawnbroker_moves()
		await step(90)
		fr.state_name = &"circle"
		fr.health.current = fr.health.max_health * 0.67
		var blow := HitInfo.new()
		blow.source = player
		blow.damage = fr.health.max_health * 0.03
		fr.receive_hit(blow)
		await step(4)
		check(fr.phase == 2 and not fr.masked and mc.hud.boss_name.text == "FRANK, THE REGENT", "phase two: the mask is off and he has a name")
		await wait_until(func() -> bool: return fr.state_name != &"roar", 200)
		fr.health.current = fr.health.max_health * 0.335
		blow.damage = fr.health.max_health * 0.03
		fr.receive_hit(blow)
		await step(3)
		check(fr.phase == 3 and fr.links.size() == 2 and fr.linked(), "phase three: two command links")
		await wait_until(func() -> bool: return fr.state_name != &"roar", 200)
		var hp := fr.health.current
		blow.damage = 40.0
		fr.receive_hit(blow)
		check(absf(hp - fr.health.current - 14.0) < 0.6, "a link takes most of the damage (%.1f)" % (hp - fr.health.current))
		for l in fr.links.duplicate():
			hit(l)
			await step(2)
		check(not fr.linked(), "links can be broken")
		fr.health.current = 1.0
		blow.damage = 50.0
		if fr.state_name == &"roar":
			await wait_until(func() -> bool: return fr.state_name != &"roar", 200)
		fr.receive_hit(blow)
		check(await wait_until(func() -> bool: return mc.state == &"final_clear", 300), "boss down")
		await step(120)
		check(is_instance_valid(fr) and not fr.is_alive(), "Frank is beaten and still there: nobody killed him")
		player.global_position = marker("mission_end") + Vector3(0, 0.1, 0)
		var con: RootConsole = null
		for i in 30:
			await get_tree().process_frame
			skip_talk()
			for c in mc.get_children():
				if c is RootConsole:
					con = c
			if con != null:
				break
		check(con != null and get_tree().paused, "the console opens")
		if con == null:
			continue
		(con.buttons["debt"] as Button).pressed.emit()
		check(is_instance_valid(con) and con.buttons.has("dial"), "the debt protocol cannot be chosen")
		(con.buttons["dial"] as Button).pressed.emit()
		(con.buttons["yes"] as Button).pressed.emit()
		var films := 0
		for k in 4:
			for i in 6:
				await get_tree().process_frame
				skip_talk()
			for c in mc.get_children():
				if c is MemoryPlayer and c.running:
					films += 1
					check(c.captions.size() >= 5, "ending film %d has its words" % films)
					c._end(true)
		check(films == (3 if extra else 2), "%d ending films (extra scene: %s)" % [films, extra])
		for i in 6:
			await get_tree().process_frame
		for c in mc.get_children():
			if c is Credits:
				c._end()
		await get_tree().process_frame
		check(mc.hud.clear_panel.visible and not get_tree().paused and Save.model.ending == "restored", "the ending leads to the receipt")

	print("Overtime")
	await load_mission("res://levels/overtime/overtime.tscn")
	var oc := mc as OvertimeController
	var f1 := 0
	var f9 := 0
	for k in 5:
		f1 += OvertimeController.make_floor(1).enemies_in(0, k)
		f9 += OvertimeController.make_floor(9).enemies_in(0, k)
		check(OvertimeController.make_floor(12).enemies_in(0, k) <= 8, "never more than 8 at once")
	check(f9 > f1, "later floors are bigger (%d, %d)" % [f1, f9])
	player.global_position = mc.zones[0].global_position - Vector3(0, 1.4, 0)
	for floor_i in 2:
		check(await wait_until(func() -> bool: return mc.spawner.running, 500), "floor %d starts" % (floor_i + 1))
		for i in 4000:
			await step()
			player.health.heal_full()
			mc.spawner.debug_kill_all()
			if not mc.spawner.running:
				break
		await step(3)
	check(oc.floor_n == 3 and Save.model.best_floor == 2 and oc.banked > 0, "two floors cleared and banked (%d, %d, %d)" % [oc.floor_n, Save.model.best_floor, oc.banked])
	await wait_until(func() -> bool: return mc.spawner.running, 500)
	player.health.damage(99999.0)
	check(await wait_until(func() -> bool: return mc.hud.clear_panel.visible, 400), "falling ends the run with a result screen")
	var copy := SaveModel.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(Save.model.to_dict())))
	check(copy.best_floor == 2, "best floor survives saving")
	if real_dialogue:
		check(talks_skipped.size() >= 6, "conversations really played (%d)" % talks_skipped.size())
	Save.reset()

## Each Regent attack: hits where it should, misses where the player's answer is.
func pawnbroker_moves() -> void:
	var b := mc.story.boss as Regent
	await step(80)
	b.attack_cooldown = 0.0
	for case in [["sweep", 3.0, 0.0, true], ["sweep", 3.0, 1.2, false], ["sweep", 8.0, 0.0, false], ["slam", 2.0, 0.0, true], ["slam", 7.0, 0.0, false], ["coins", 6.0, 0.0, true]]:
		b.forced_attack = case[0]
		b.global_position = b.centre + Vector3(0, 0.05, 0)
		b.velocity = Vector3.ZERO
		b.start_attack_named(case[0])
		player.health.heal_full()
		player.change_state(&"idle")
		var hp := player.health.current
		for i in 150:
			if b.state_name == &"recover" and case[0] != "coins":
				break
			player.global_position = b.centre + Vector3(case[1], 0.05 + case[2], 0)
			player.velocity = Vector3.ZERO
			await step()
		check((player.health.current < hp) == case[3], "%s at %.0f m, %.1f m up: %s" % [case[0], case[1], case[2], "hits" if case[3] else "misses"])
		get_tree().call_group("orbs", "queue_free")
		await step(2)
	b.start_attack_named("freeze")
	check(await wait_until(func() -> bool: return b.freezes.size() == 3, 120), "three freeze circles")
	player.global_position = b.freezes[1][0] + Vector3(0, 0.05, 0)
	await step(2)
	check(TimeDebt.drain_mult == 2.0, "borrowing burns double inside a circle")
	b.freezes.clear()
	await step(2)
	check(TimeDebt.drain_mult == 1.0, "and is normal outside")
	b.forced_attack = ""
