extends Node3D
## A flat cover above head height, with no collision of its own (a shop awning), must not hide the player.
## godot --headless --fixed-fps 60 res://tests/sim/sim_camera_overhead.tscn
var fails := 0
func check(ok: bool, msg: String) -> void:
	print("  ok   " if ok else "  FAIL ", msg)
	if not ok: fails += 1
func step(n: int) -> void:
	for i in n: await get_tree().process_frame
	await get_tree().physics_frame
func _ready() -> void:
	var level := Node3D.new()
	add_child(level)
	var awning := MeshInstance3D.new()
	awning.name = "zone_test"
	var box := BoxMesh.new()
	box.size = Vector3(6, 0.1, 3)
	awning.mesh = box
	awning.position = Vector3(0, 2.6, 1.8)
	level.add_child(awning)
	CameraRig.setup_overhead(level)
	var target := Node3D.new()
	add_child(target)
	var rig := (load("res://camera/camera_rig.tscn") as PackedScene).instantiate() as CameraRig
	rig.target = target
	add_child(rig)
	rig.pitch = 0.6
	await step(240)
	var chest := target.global_position + Vector3(0, 1.2, 0)
	var cam := rig.cam.global_position
	# measured against the mesh itself, so it cannot pass just because the ray-only copy is missing
	var cover := awning.transform * awning.get_aabb()
	check(cover.intersects_segment(cam, chest) == null, "camera sees the player under the awning (cam y %.2f)" % cam.y)
	check(rig.arm.get_hit_length() > rig.arm.spring_length * 0.95, "  without zooming in")
	var last := rig.cam.global_position
	var jump := 0.0
	for i in 60:
		await step(1)
		jump = maxf(jump, rig.cam.global_position.distance_to(last))
		last = rig.cam.global_position
	check(jump < 0.05, "  and stays still (largest step %.3f m)" % jump)
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
