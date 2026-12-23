extends "res://tests/sim/sim_missions.gd"
## The seven missions of Acts Two to Four, start to finish without fighting (same checks as Missions 2-5), their hazards,
## their bosses, and the order of the whole campaign.
func run() -> void:
	seed(5)
	max_lights = 34
	Save.reset()
	for i in range(1, Campaign.ORDER.size()):
		check(not Save.model.unlocked(Campaign.ORDER[i]), "%s is shut on a new save" % Campaign.ORDER[i])
	for id in Campaign.ORDER:
		check(ResourceLoader.exists("res://levels/missions/mission_%02d.tscn" % int(id)), "mission file %s" % id)
		check(Campaign.missions_of(Campaign.town_of(id)).has(id), "mission %s has a town" % id)
	var want := {6: 4, 7: 3, 8: 3, 9: 4, 10: 4, 11: 5, 12: 2}
	for id in want:
		print("Mission file ", id)
		await load_mission("res://levels/missions/mission_%02d.tscn" % id)
		check_level(id, want[id], [8, 8, 8, 8, 8])
		if id == 8:
			await tide()
		if id == 10:
			await belts()
		if id == 9:
			var w := mc.level.get_node("shift_wall_01") as Node3D
			var home := w.global_position
			check(await wait_until(func() -> bool: return w.global_position.distance_to(home) > 1.0, 900), "bookcases move by themselves")
			await lean()
		await run_arenas(id)
		if mc.boss_enabled:
			check(await wait_until(func() -> bool: return mc.story.boss != null, 300), "M%d boss comes" % id)
			check(mc.story.boss is ActBoss, "M%d right boss" % id)
			await step(90)
			mc.story.boss.debug_kill()
		await finish(id)
		check(mc.state == &"done" and Save.model.cleared(str(id)), "M%d saved" % id)

## Leaning on a bookcase must not hold it where it is.
func lean() -> void:
	var w := mc.level.get_node("shift_wall_03") as Node3D
	await wait_until(func() -> bool: return mc.pieces.shifted and w.global_position.x > -1.6, 1200)
	var side := w.global_position + Vector3(2.0, 0.05, 0.66)
	var home := w.global_position.x
	var moved := false
	for i in 700:
		player.global_position = side
		player.velocity = Vector3.ZERO
		await step()
		if absf(w.global_position.x - home) > 3.0:
			moved = true
			break
	check(moved, "a bookcase you lean on still slides away")
	await load_mission("res://levels/missions/mission_09.tscn")

func tide() -> void:
	var h := mc.hazards
	check(h.tides.size() == 2, "two halls flood")
	player.global_position = mc.zones[0].global_position - Vector3(0, 1.4, 0)
	await wait_until(func() -> bool: return mc.state == &"arena", 60)
	var wet := (mc.level.get_node("tide_01") as Node3D).global_position + Vector3(0, 0.05, 9)
	h.phase = &"warn"
	h.t = Hazards.WARN_S - 0.05
	for i in 200:
		player.global_position = wet
		player.velocity = Vector3.ZERO
		mc.spawner.debug_kill_all()
		await step()
	check(h.soaked >= 2, "standing in the water hurts (%d)" % h.soaked)
	var dry: Vector3 = (mc.level as ActLevel).refuges[0] + Vector3(0, 0.05, 0)
	h.phase = &"warn"
	h.t = Hazards.WARN_S - 0.05
	var before := h.soaked
	for i in 200:
		player.global_position = dry
		player.velocity = Vector3.ZERO
		await step()
	check(h.soaked == before, "a desk is dry")
	await load_mission("res://levels/missions/mission_08.tscn")

func belts() -> void:
	var b := mc.level.get_node("belt_01") as Node3D
	player.global_position = b.global_position + Vector3(0, 0.05, 0)
	player.velocity = Vector3.ZERO
	await step(5)
	var z := player.global_position.z
	await step(60)
	check(absf(player.global_position.z - z) > 1.5, "a belt carries you (%.1f m)" % (player.global_position.z - z))
	await load_mission("res://levels/missions/mission_10.tscn")
