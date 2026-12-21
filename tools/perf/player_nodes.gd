extends Node
func _ready() -> void:
	var m: Node = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	for i in 30: await get_tree().physics_frame
	var e := m.get_node("Player")
	var tot := 0
	for n in e.find_children("*", "VisualInstance3D", true, false):
		var s := 0
		if n is MeshInstance3D and n.mesh != null:
			s = n.mesh.get_surface_count()
		if n.is_visible_in_tree():
			tot += maxi(s, 1)
		print("PL %-22s %-16s surf=%d vis=%s" % [n.name, n.get_class(), s, n.is_visible_in_tree()])
	print("PL total ", tot)
	get_tree().quit()
