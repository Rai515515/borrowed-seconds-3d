extends Node
## All three towns at every stage of the story: nobody stands in a wall, everybody has something to say, stores sell, side
## jobs go from asked to paid, Pip travels, each arch leads to the right mission.
var fails := 0
var hub: Node

func check(ok: bool, msg: String) -> void:
	if not ok:
		fails += 1
		print("  FAIL ", msg)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func open(town: String) -> void:
	if hub != null:
		hub.queue_free()
		await frames(3)
	get_tree().paused = false
	hub = (load(Campaign.TOWNS[town][1]) as PackedScene).instantiate()
	add_child(hub)
	for i in 6:
		await get_tree().physics_frame
	for c in hub.get_children():
		if c is MemoryPlayer:
			c.t = c.duration_s
	await frames(6)
	if hub._beating:
		hub._end_overtime_rise()
	get_tree().paused = false

func modal(kind: Variant) -> Node:
	for c in hub.get_children():
		if is_instance_of(c, kind) and not c.is_queued_for_deletion():
			return c
	return null

func _ready() -> void:
	Save.reset()
	for id in Campaign.ORDER:
		for t in Campaign.TOWN_ORDER:
			if not Campaign.town_open(t):
				continue
			await open(t)
			check(hub.town_id == t and hub._entry != null, t + " has an exit")
			for who in hub.people.npcs:
				var n: Node3D = hub.people.npcs[who]
				check(not Townsfolk.lines_for(hub.people.info[who]).is_empty(), "%s says nothing (%s, before %s)" % [who, t, id])
				var q := PhysicsShapeQueryParameters3D.new()
				var c := CapsuleShape3D.new()
				c.radius = 0.35
				c.height = 1.3
				q.shape = c
				q.transform.origin = n.global_position + Vector3(0, 0.95, 0)
				q.collision_mask = CombatConsts.L_WORLD
				check(hub.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty(), "%s stands in something (%s)" % [who, t])
				check(absf(n.global_position.y - hub.ground_y(n.global_position.x, n.global_position.z)) < 0.05, "%s stands on the floor" % who)
			var here := str(hub.mission)
			check(Campaign.town_of(here) == t and Save.model.unlocked(here), "%s arch leads to %s" % [t, here])
			if Campaign.town_of(Campaign.next_mission()) == t:
				check(here == Campaign.next_mission(), "%s arch leads to the next mission" % t)
		Save.model.record_clear(id, "B", 200.0)
	# stores
	for s in [["tide", "marrow", "tickmag"], ["row", "tansy", "coat_tide"], ["row", "ilse", "weight"], ["market", "ilse_m", "mend"]]:
		await open(s[0])
		for j in Jobs.LIST:
			Save.model.jobs[j] = "done"
		Save.model.chips = 2000
		hub.people.talk(s[1])
		await frames(2)
		var shop := modal(Shop) as Shop
		check(shop != null, s[1] + " opens a store")
		if shop != null:
			shop.purchase(s[2])
			check(Save.model.chips < 2000, "%s sold %s" % [s[1], s[2]])
			shop.close()
	check(Save.model.coat == "coat_tide", "the new coat is worn")
	# every side job, asked to paid
	Save.model.jobs = {}
	for id in Jobs.LIST:
		Save.model.jobs = {}
		Save.model.moves["gauntlets"] = true
		var j: Dictionary = Jobs.LIST[id]
		check(Jobs.offered(id), id + " is offered")
		await open(j["town"])
		var giver: String = j["giver"]
		if giver == "ito":
			hub.people_job("ito")
		else:
			check(hub.people.info.has(giver), "%s: %s is in town" % [id, giver])
			if not hub.people.info.has(giver):
				continue
			for other in Jobs.LIST:      # one at a time
				if other != id and Jobs.LIST[other]["giver"] == giver:
					Save.model.jobs[other] = "done"
			hub.people.talk(giver)
		await frames(2)
		var ask := modal(InfoPanel) as InfoPanel
		check(ask != null, id + ": the question comes up")
		if ask == null:
			continue
		if j["kind"] == "fight":
			Save.model.jobs[id] = "open"
			ask.close()
			Jobs.set_ready(id)
		else:
			ask.close()
			ask.accepted.emit()
			await frames(2)
			check(Jobs.state(id) == "open", id + " taken")
			if j["kind"] == "deliver":
				var where := "tide" if j["to"] == "oru" else "row"
				if Townsfolk.PEOPLE[where].any(func(p: Dictionary) -> bool: return p["id"] == j["to"] and Townsfolk.here(p)):
					await open(where)
					hub.people.talk(j["to"])
				else:
					await open("market")
					hub.people.talk(j["to"] + "_m")
				check(Jobs.state(id) == "ready", id + " delivered")
				await open(j["town"])
			else:
				for f in j["flags"]:
					Save.model.mark_talked(f)
		var chips := Save.model.chips
		if giver == "ito":
			hub.people_job("ito")
		else:
			hub.people.talk(giver)
		check(Jobs.state(id) == "done" and Save.model.chips == chips + int(j["pay"]), id + " paid")
		await frames(2)
	# travel
	await open("market")
	hub.people.talk("pip")
	await frames(2)
	var map := modal(TravelPanel) as TravelPanel
	check(map != null and map.buttons.size() == 3 and not (map.buttons["tide"] as Button).disabled, "Pip's map")
	if map != null:
		map.close()
	hub.queue_free()
	hub = null
	await frames(3)
	# the fights of the side jobs
	for id in Jobs.LIST:
		if Jobs.LIST[id]["kind"] != "fight":
			continue
		Save.model.jobs[id] = "open"
		get_tree().root.set_meta("job_id", id)
		get_tree().root.set_meta("job_town", Jobs.LIST[id]["town"])
		var m := (load("res://levels/missions/job.tscn") as PackedScene).instantiate()
		add_child(m)
		for i in 5:
			await get_tree().physics_frame
		var mc := m.get_node("MissionController") as JobController
		mc.player.global_position = mc.zones[0].global_position - Vector3(0, 1.4, 0)
		for i in 5000:
			await get_tree().physics_frame
			mc.player.health.heal_full()
			mc.spawner.debug_kill_all()
			if mc.state == &"final_clear":
				break
		check(mc.state == &"final_clear", id + " fight ends")
		check(Jobs.LIST[id]["rule"] != "fists" or mc.player.weapon == &"gauntlets", id + " gives you the fists")
		mc.player.global_position = (mc.level.get_node("mission_end") as Node3D).global_position + Vector3(0, 0.1, 0)
		for i in 8:
			await get_tree().physics_frame
		check(Jobs.state(id) == "ready" or mc.failed != "", id + " is ready to be paid (%s)" % Jobs.state(id))
		m.queue_free()
		await frames(3)
		get_tree().paused = false
	print("SIM PASS" if fails == 0 else "SIM FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
