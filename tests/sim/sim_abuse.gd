extends Node
## Tries to break every level the way a tester would: runs, jumps, dodges, air-dodges, launches and slams into walls,
## gates and corners for minutes, with every bought move owned. Fails if the player ever gets past a shut gate, leaves
## the level, sinks into a wall or falls out; or if an enemy ends up where the player cannot fight it.
## Run: godot --headless --fixed-fps 60 res://tests/sim/sim_abuse.tscn    (ABUSE_S = seconds per spot, default 14)
var fails := 0
var m: Node
var mc: MissionController
var p: Player
var secs := 14.0
var rng := RandomNumberGenerator.new()

func check(ok: bool, msg: String) -> void:
	if not ok:
		fails += 1
		print("  FAIL ", msg)

func step(n: int = 1) -> void:
	for i in n:
		await get_tree().physics_frame

func all_moves() -> void:
	Save.reset()
	for id in ShopData.MOVES:
		Save.model.moves[id] = true
	Save.model.moves["gauntlets"] = true
	Save.model.moves["rewind_dash"] = true

func open(path: String) -> void:
	if m != null:
		m.queue_free()
		await step(3)
	all_moves()
	m = (load(path) as PackedScene).instantiate()
	add_child(m)
	await step(6)
	mc = m.get_node_or_null("MissionController")
	p = m.get_node("Player")
	p.input.simulated = true

## True if the player's chest is inside something solid.
func in_wall() -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p.global_position + Vector3(0, 0.9, 0)
	q.collision_mask = CombatConsts.L_WORLD
	return not p.get_world_3d().direct_space_state.intersect_point(q, 1).is_empty()

## Random but wall-hungry play: pick a heading, hold it, throw moves at it.
func mash(frames_left: int, ok: Callable, what: String) -> bool:
	var dir := Vector2.UP
	var hold := 0
	var stuck_in := 0
	for f in frames_left:
		if hold <= 0:
			hold = rng.randi_range(20, 80)
			dir = Vector2.from_angle(rng.randf() * TAU)
		hold -= 1
		p.input.sim_move = dir
		var r := rng.randf()
		if r < 0.05: p.input.press(&"jump")
		elif r < 0.055: p.input.release(&"jump")
		elif r < 0.09: p.input.tap(&"dodge")
		elif r < 0.12: p.input.tap(&"attack")
		elif r < 0.125: p.input.press(&"attack")
		elif r < 0.14: p.input.release(&"attack")
		elif r < 0.142: p.input.tap(&"weapon_switch")
		elif r < 0.146: p.input.tap(&"lock_on")
		p.health.heal_full()
		TimeDebt.debt = 0.0
		await step()
		if mc == null and m._busy:   # hub: walked into a mission entry; stay in this test scene
			return true
		if p.state_name == &"dead":
			continue
		stuck_in = stuck_in + 1 if in_wall() else 0
		if stuck_in > 20:
			check(false, "%s: inside a wall at %s" % [what, p.global_position.snapped(Vector3.ONE * 0.1)])
			return false
		if not ok.call():
			check(false, "%s: got out to %s (state %s, move %s)" % [what, p.global_position.snapped(Vector3.ONE * 0.1), p.state_name, p.current_move_id])
			return false
	p.input.sim_move = Vector2.ZERO
	p.input.release(&"attack")
	p.input.release(&"jump")
	return true

func arena_box(a: int) -> AABB:
	var z := mc.zones[a]
	var half := ((z.get_child(0) as CollisionShape3D).shape as BoxShape3D).size * 0.5 + Vector3(3.0, 0, 3.0)
	return AABB(z.global_position - half, half * 2.0)

## Stands on the highest thing in the arena that a double jump can reach: the enemies must answer.
func perch(where: String, c: Vector3) -> void:
	var space := mc.level.get_world_3d().direct_space_state
	var best := Vector3.INF
	var box := arena_box(mc.current_arena)
	for ix in 24:
		for iz in 24:
			var x := lerpf(box.position.x + 1.5, box.end.x - 1.5, ix / 23.0)
			var z := lerpf(box.position.z + 1.5, box.end.z - 1.5, iz / 23.0)
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, c.y + 3.6, z), Vector3(x, c.y - 1.0, z), CombatConsts.L_WORLD)
			var hit := space.intersect_ray(q)
			if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.9 and hit["position"].y > c.y + 1.4 and (best == Vector3.INF or hit["position"].y > best.y):
				best = hit["position"]
	if best == Vector3.INF:
		return
	mc.spawner.clear_all()
	for k in 3:
		mc.spawner.spawn_enemy("clocker", mc.spawner.markers_for(mc.current_arena)[k].global_position)
	mc.spawner.running = true
	var before := mc.fair.throws
	p.global_position = best + Vector3(0, 0.05, 0)
	p.velocity = Vector3.ZERO
	await step(3)
	if not p.is_on_floor():
		return
	if mc.fair.reachable(mc.spawner.alive[0]):
		return    # they can walk up here
	for f in 420:
		p.input.sim_move = Vector2.ZERO
		p.health.heal_full()
		if p.global_position.y < best.y - 0.4:   # knocked off: climb back up
			p.global_position = best + Vector3(0, 0.05, 0)
			p.velocity = Vector3.ZERO
		await step()
	check(mc.fair.throws > before, "%s: standing at %s is a safe spot" % [where, best.snapped(Vector3.ONE * 0.1)])

func _ready() -> void:
	if OS.get_environment("ABUSE_S") != "":
		secs = float(OS.get_environment("ABUSE_S"))
	rng.seed = int(OS.get_environment("ABUSE_SEED")) if OS.get_environment("ABUSE_SEED") != "" else 4
	seed(rng.seed)
	await run()
	Save.reset()
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)

func run() -> void:
	for path in ["res://levels/missions/mission_01.tscn", "res://levels/missions/mission_02.tscn", "res://levels/missions/mission_03.tscn",
			"res://levels/missions/mission_04.tscn", "res://levels/missions/mission_05.tscn", "res://levels/overtime/overtime.tscn"]:
		var tag: String = path.get_file().get_basename()
		print(tag)
		await open(path)
		for a in mc.arena_count:
			mc.next_arena = a
			mc.state = &"between"
			var c := mc.zones[a].global_position
			c.y = mc.floor_y(c) + 0.1
			p.global_position = c
			p.spawn_transform.origin = c
			await step(8)
			if mc.state != &"arena":
				check(false, "%s arena %d does not start" % [tag, a + 1])
				continue
			mc.spawner.stop()
			var box := arena_box(a)
			var lowest := box.position.y - 3.0
			var where := "%s arena %d" % [tag, a + 1]
			await mash(int(secs * 60), func() -> bool:
				var q := p.global_position
				var side := mc.level.has_node("timegate_01") and absf(q.x) > box.size.x * 0.5 - 1.0    # closets are allowed
				return q.y > lowest and q.y < box.position.y + 9.5 and q.z > box.position.z - 0.5 and q.z < box.end.z + 0.5 and (side or absf(q.x) <= box.size.x * 0.5 + 0.5), where)
			# enemies thrown about: hits from everywhere, they must stay where they can be fought
			for t in ["clocker", "rusher", "winder", "pinger", "clocker"]:
				mc.spawner.spawn_enemy(t, c + Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3)))
			mc.spawner.running = true
			p.global_position = c
			for f in int(secs * 30):
				if f % 40 == 0:
					for e in mc.spawner.alive:
						var i := HitInfo.new()
						i.damage = 0.0
						i.knockback = Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU) * 14.0
						i.launch_height = 2.5 if rng.randf() < 0.5 else 0.0
						e.warp_left = 0.0
						e.receive_hit(i)
				p.health.heal_full()
				await step()
			await step(150)
			for e in mc.spawner.alive:
				check(box.grow(0.6).has_point(Vector3(e.global_position.x, box.get_center().y, e.global_position.z)) and e.global_position.y > lowest, "%s: %s ended up at %s" % [where, e.data.id, e.global_position.snapped(Vector3.ONE * 0.1)])
			if a == 0 or tag != "mission_05":
				await perch(where, c)
			mc.spawner.stop()
			mc.spawner.clear_all()
			await step(2)
	print("hub")
	await open("res://levels/hub/hub.tscn")
	mc = null
	m._entry = null      # no leaving for a mission or the training room from here
	m._door = null
	p.global_position = Vector3(0, 0.1, 6)
	await mash(int(secs * 180), func() -> bool:
		if m._busy:
			return true
		return p.global_position.y > -1.0, "hub")
