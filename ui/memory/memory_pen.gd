extends Node3D
## Memories 3 and 5: the hand that signs (order 7.2). He signs with his LEFT hand, so the hand and the pen are mirrored.
func _ready() -> void:
	var old := get_parent().find_child("contract", true, false) as Node3D
	if old != null:
		old.visible = false
	var set_node := (load("res://assets/models/vignettes/bs3d_env_vignette_pen.glb") as PackedScene).instantiate() as Node3D
	add_child(set_node)
	var tip := (set_node.find_child("pen", true, false) as Node3D).position.x
	for n in ["hand_signing", "pen"]:
		var p := set_node.find_child(n, true, false) as Node3D
		p.transform = Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3(2.0 * tip, 0, 0)) * p.transform
