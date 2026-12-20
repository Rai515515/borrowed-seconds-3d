extends Node
## Duet playtest 2: worst-case camera scan. Every walkable 1 m grid point x 8 camera directions (default pitch/distance,
## spring arm hits CAMERA_BLOCK only). Ray camera -> chest against the visible level; hits closer than 2.2 m ignored (near fade).
const SPACES := [["start", -4, 4, 6, 14], ["a1", -12, 12, -18, 6], ["alley1", -4, 4, -30, -18], ["a2", -12, 12, -50, -30],
	["alley2", -4, 4, -62, -50], ["a3", -14, 14, -90, -62]]
var m: Node
var f := 0
var hub := false
func _ready() -> void:
	hub = OS.get_environment("SCAN") == "hub"
	if hub:
		m = (load("res://assets/models/hub/bs3d_level_hub.glb") as PackedScene).instantiate()
	else:
		m = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
func _physics_process(_d: float) -> void:
	f += 1
	if f == 5:
		var lvl: Node = m
		if hub:
			CameraRig.setup_level_layers(m)
		else:
			lvl = m.get_node("MissionController").level
		for mi in lvl.find_children("*", "MeshInstance3D", true, false):
			if String(mi.name).contains("sky") or (mi as MeshInstance3D).mesh == null: continue
			var sb := StaticBody3D.new(); sb.collision_layer = 1 << 9; sb.collision_mask = 0
			var cs := CollisionShape3D.new(); cs.shape = (mi as MeshInstance3D).mesh.create_trimesh_shape()
			sb.add_child(cs); mi.add_child(sb)
		# open the gates so they don't count as blockers inside arenas
	if f == 10:
		scan(); get_tree().quit()
func scan() -> void:
	var ss := get_viewport().get_world_3d().direct_space_state
	var hot := {}
	var spaces: Array = SPACES
	if hub:
		spaces = [["hub", -14, 14, -14, 14], ["exitst", -4, 4, 14, 24]]
	for sp in spaces:
		var tot := 0; var occ := 0
		for xi in range(int(sp[1]) + 1, int(sp[2])):
			for zi in range(int(sp[3]) + 1, int(sp[4])):
				var p := Vector3(xi, 0, zi)
				var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 3, 0), p + Vector3(0, -1, 0), 1)
				var r := ss.intersect_ray(q)
				if r.is_empty() or r["position"].y > 0.25: continue
				p.y = r["position"].y
				var pp := PhysicsPointQueryParameters3D.new(); pp.collision_mask = 1
				var clear := true
				for h in [0.5, 1.2]:
					pp.position = p + Vector3(0, h, 0)
					if not ss.intersect_point(pp).is_empty(): clear = false
				if not clear: continue
				for k in 8:
					var yaw := k * TAU / 8.0
					var back := Vector3(sin(yaw), 0, cos(yaw))
					var right := Vector3(cos(yaw), 0, -sin(yaw))
					var pivot := p + Vector3(0, 1.55, 0) + right * 0.3
					var dir := (back * cos(0.22) + Vector3.UP * sin(0.22)).normalized()
					var dist := 4.2
					var aq := PhysicsRayQueryParameters3D.create(pivot, pivot + dir * dist, 32)
					var ar := ss.intersect_ray(aq)
					if not ar.is_empty(): dist = max(0.3, pivot.distance_to(ar["position"]) - 0.15)
					var cam := pivot + dir * dist
					var oq := PhysicsRayQueryParameters3D.create(cam, p + Vector3(0, 1.2, 0), 1 << 9)
					var orr := ss.intersect_ray(oq)
					tot += 1
					if not orr.is_empty() and cam.distance_to(orr["position"]) > 2.2:
						occ += 1
						var key := "%s (%d,%d)" % [sp[0], xi / 2 * 2, zi / 2 * 2]
						hot[key] = hot.get(key, 0) + 1
		print("SCAN %s views=%d blocked=%.1f%%" % [sp[0], tot, 100.0 * occ / max(tot, 1)])
	var ks := hot.keys(); ks.sort_custom(func(a, b): return hot[a] > hot[b])
	for i in min(12, ks.size()): print("HOT ", ks[i], " ", hot[ks[i]])
