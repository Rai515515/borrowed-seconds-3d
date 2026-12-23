extends Node
## The camera pivot and lens stay on the player's side of the alley walls, also at dodge speed toward a wall.
## Run: godot --headless --fixed-fps 60 res://tests/sim/sim_camera_walls.tscn
var fails := 0

func check(ok: bool, msg: String) -> void:
	print("  ok   " if ok else "  FAIL ", msg)
	if not ok:
		fails += 1

func wall_between(rig: CameraRig, from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to, CameraRig.CAMERA_BLOCK)
	return not rig.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _ready() -> void:
	var m: Node = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	for i in 20:
		await get_tree().physics_frame
	var rig: CameraRig = m.get_node("CameraRig")
	var body := CharacterBody3D.new()   # stands still but reports dodge speed, the worst look-ahead
	body.collision_layer = 0
	body.collision_mask = 0
	add_child(body)
	rig.target = body
	var hits_wall := false   # the test is only worth something if the look-ahead point is past a wall
	for z in [-22.0, -25.0]:
		for dir in [-1.0, 1.0]:
			body.global_position = Vector3(2.0 * dir, 0.05, z)
			body.velocity = Vector3(12.0 * dir, 0, 0)
			var chest := body.global_position + Vector3(0, 1.55, 0)
			hits_wall = hits_wall or wall_between(rig, chest, chest + body.velocity * rig.look_ahead_s)
			rig.global_position = chest
			var bad := 0
			for k in 8:
				rig.yaw = k * TAU / 8.0
				for i in 12:
					rig._idle_input_t = 0.0   # no auto-recentre: keep the angle under test
					await get_tree().physics_frame
				if wall_between(rig, chest, rig.global_position) or wall_between(rig, rig.global_position, rig.cam.global_position):
					bad += 1
			check(bad == 0, "alley z %.0f, dodging to x %+.0f: camera inside the walls (%d of 8 angles bad)" % [z, dir, bad])
	check(hits_wall, "the look-ahead point really is past a wall (test is meaningful)")
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
