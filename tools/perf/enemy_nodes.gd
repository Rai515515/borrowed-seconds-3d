extends Node
## Lists every drawable node (and surface count) of each enemy scene: where its draw calls come from.
func _ready() -> void:
	for p in ["clocker","rusher","winder","collector"]:
		var e := (load("res://enemies/%s/%s.tscn" % [("clocker" if p != "collector" else "collector"), p]) as PackedScene).instantiate()
		add_child(e)
		await get_tree().process_frame
		var tot := 0
		for n in e.find_children("*", "VisualInstance3D", true, false):
			var s := 0
			if n is MeshInstance3D and n.mesh != null:
				s = n.mesh.get_surface_count()
			if n.is_visible_in_tree():
				tot += maxi(s, 1)
			print("ENEMY %s %-18s %-16s surf=%d vis=%s" % [p, n.name, n.get_class(), s, n.is_visible_in_tree()])
		print("ENEMY ", p, " total draw items ", tot)
	get_tree().quit()
