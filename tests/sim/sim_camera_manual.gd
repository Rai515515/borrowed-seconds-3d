extends Node
## Desktop camera-relative strafe/backpedal must not feed its own velocity back
## to the camera; a deliberate keyboard/pad orbit while locked must be respected.
var fails := 0
func check(ok: bool, msg: String) -> void:
	print("  ok   " if ok else "  FAIL ", msg)
	if not ok: fails += 1
func frames(n: int) -> void:
	for i in n: await get_tree().process_frame
func _ready() -> void:
	var m := (load("res://levels/test/arena_m1.tscn") as PackedScene).instantiate()
	add_child(m)
	await frames(8)
	var p := m.get_node("Player") as Player
	var rig := get_tree().get_first_node_in_group("camera_rig") as CameraRig
	p.input.simulated = true
	p.set_lock(null)
	for stick in [Vector2.RIGHT, Vector2.DOWN, Vector2(0.7, -0.7)]:
		p.input.sim_move = Vector2.ZERO
		p.global_position = p.spawn_transform.origin
		p.velocity = Vector3.ZERO
		rig.yaw = 0.0
		rig._idle_input_t = rig.recentre_after_s + 0.2
		await frames(4)
		var initial := rig.yaw
		p.input.sim_move = stick
		await frames(20)
		check(absf(wrapf(rig.yaw - initial, -PI, PI)) < 0.04,
			"camera holds yaw for desktop stick %s (delta %.3f)" % [stick, rig.yaw - initial])
	p.input.sim_move = Vector2.ZERO
	p.global_position = p.spawn_transform.origin
	p.velocity = Vector3.ZERO
	var d := get_tree().get_first_node_in_group("targetable") as Node3D
	p.set_lock(d)
	await frames(75)
	var from := rig.yaw
	Input.action_press(&"cam_right")
	await frames(12)
	Input.action_release(&"cam_right")
	# At 60 Hz 12 frames with the default orbit speed move about 0.52 rad.
	check(absf(wrapf(rig.yaw - from, -PI, PI)) > 0.43, "locked camera does not fight deliberate camera orbit")
	await frames(75)
	var to := d.global_position - p.global_position
	check(absf(wrapf(rig.yaw - atan2(-to.x, -to.z), -PI, PI)) < 0.15,
		"lock-on framing resumes after input is idle")
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
