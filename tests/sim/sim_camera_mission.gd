extends Node
## A real mission must hand its awnings to the camera (the mission_controller.gd call), or the camera fix is dead code.
func _ready() -> void:
	var m: Node = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	for i in 3: await get_tree().process_frame
	var found := 0
	for b in m.find_children("*", "StaticBody3D", true, false):
		if (b as StaticBody3D).collision_layer == CameraRig.OVERHEAD:
			found += 1
	print("  overhead cover bodies: ", found)
	print("SIM PASS" if found > 0 else "SIM FAIL mission gives the camera no overhead cover")
	get_tree().quit(0 if found > 0 else 1)
