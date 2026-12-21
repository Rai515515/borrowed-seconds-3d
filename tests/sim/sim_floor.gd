extends Node
## Floor & wall check: walks a grid over the hub and Mission 1 with the player's own capsule
## (radius 0.35, height 1.7, world collisions = layer 1). Every reachable spot must have floor,
## and any direction the player can walk freely must land on floor within a step (0.5 m).
## A free step into a missing floor is reported as a hole / boundary-wall gap.
## Run: godot --headless --fixed-fps 60 res://tests/sim/sim_floor.tscn
const STEP := 0.4
const MASK := 1
const WALK_Y := 0.9        # capsule centre above the floor
const STEP_UP := 0.5       # highest floor change counted as the same level
const MAX_GAPS := 40

var fails := 0
var space: PhysicsDirectSpaceState3D
var shape := CapsuleShape3D.new()
var params := PhysicsShapeQueryParameters3D.new()

func check(ok: bool, msg: String) -> void:
	if ok:
		print("  ok   ", msg)
	else:
		fails += 1
		print("  FAIL ", msg)

func floor_below(x: float, z: float, from_y: float, to_y: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, from_y, z), Vector3(x, to_y, z), MASK)
	var hit := space.intersect_ray(q)
	return hit.position.y if hit else NAN

func capsule_free(x: float, y_floor: float, z: float) -> bool:
	params.transform = Transform3D(Basis(), Vector3(x, y_floor + WALK_Y, z))
	return space.intersect_shape(params, 1).is_empty()

func walk_blocked(from: Vector3, floor_y: float, to: Vector3) -> bool:
	params.transform = Transform3D(Basis(), Vector3(from.x, floor_y + WALK_Y, from.z))
	params.motion = Vector3(to.x - from.x, 0.0, to.z - from.z)
	var r := space.cast_motion(params)
	return r[0] < 0.999

func scan(label: String, scene_path: String, spawn_hint: Vector3) -> void:
	get_tree().change_scene_to_file(scene_path)
	var scene: Node = null
	for i in 120:
		await get_tree().process_frame
		if get_tree().current_scene != null and get_tree().current_scene.scene_file_path == scene_path:
			scene = get_tree().current_scene
			break
	if scene == null:
		check(false, "%s: scene failed to load" % label)
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	space = get_tree().root.world_3d.direct_space_state
	var mc: Node = scene.get_node_or_null("MissionController")
	if mc != null:
		for gi in range(1, 6):
			mc.gate_open[gi] = false
			mc.set_gate(gi, true, true)   # scan the whole mission, not only the start zone
	var p: Node3D = scene.get_node_or_null("Player")
	var start_pos := p.global_position if p != null else spawn_hint
	var sx := roundf(start_pos.x / STEP) * STEP
	var sz := roundf(start_pos.z / STEP) * STEP
	var sy := floor_below(sx, sz, start_pos.y + 2.5, start_pos.y - 3.0)
	if is_nan(sy):
		check(false, "%s: no floor at spawn (%.1f, %.1f)" % [label, sx, sz])
		return
	var visited := {}
	var cell_y := {}
	var queue: Array[Vector2i] = [Vector2i(roundi(sx / STEP), roundi(sz / STEP))]
	var key0 := String.num_int64(queue[0].x * 100000 + queue[0].y)
	visited[key0] = true
	cell_y[key0] = sy
	var gaps := {}
	var min_x := sx; var max_x := sx; var min_z := sz; var max_z := sz
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var qi := 0
	while qi < queue.size():
		var c: Vector2i = queue[qi]; qi += 1
		var ck := String.num_int64(c.x * 100000 + c.y)
		var cy: float = cell_y[ck]
		var from := Vector3(c.x * STEP, 0, c.y * STEP)
		for d in dirs:
			var n: Vector2i = c + d
			var nk := String.num_int64(n.x * 100000 + n.y)
			if visited.has(nk):
				continue
			var to := Vector3(n.x * STEP, 0, n.y * STEP)
			if walk_blocked(from, cy, to):
				continue   # wall, prop or closed gate: boundary is solid
			var ny := floor_below(to.x, to.z, cy + 1.2, cy - STEP_UP - 0.1)
			if not is_nan(ny) and absf(ny - cy) <= STEP_UP and capsule_free(to.x, ny, to.z):
				visited[nk] = true
				cell_y[nk] = ny
				queue.append(n)
				min_x = minf(min_x, to.x); max_x = maxf(max_x, to.x)
				min_z = minf(min_z, to.z); max_z = maxf(max_z, to.z)
			elif capsule_free(to.x, cy, to.z) and not gaps.has(nk):
				gaps[nk] = to   # player can walk here freely, but there is no floor under the next step
	print("FLOOR %s: reachable cells=%d (about %.1f x %.1f m, x %.1f..%.1f, z %.1f..%.1f), holes=%d" % [
		label, visited.size(), max_x - min_x, max_z - min_z, min_x, max_x, min_z, max_z, gaps.size()])
	if gaps.size() > 0:
		var n := 0
		for k in gaps:
			if n >= MAX_GAPS:
				break
			var g: Vector3 = gaps[k]
			print("  HOLE %s at (%.1f, %.1f) next to floor y=%.2f" % [label, g.x, g.z, cell_y.get(String.num_int64(roundi(g.x / STEP) * 100000 + roundi(g.z / STEP)), 0.0)])
			n += 1
	check(visited.size() > 50, "%s: reachable floor area found (%d cells)" % [label, visited.size()])
	check(gaps.is_empty(), "%s: no walk-off holes or boundary gaps (%d)" % [label, gaps.size()])

func _ready() -> void:
	shape.radius = 0.35
	shape.height = 1.7
	params.shape = shape
	params.collision_mask = MASK
	params.margin = 0.02
	await get_tree().process_frame
	Save.reset()
	TimeDebt.reset_run(10.0, 10.0)
	TimeDebt.debt = 0.0
	get_tree().current_scene = null
	await scan("hub", "res://levels/hub/hub.tscn", Vector3(0, 0.05, 11))
	await scan("mission1", "res://levels/missions/mission_01.tscn", Vector3(0, 0.05, 10))
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
