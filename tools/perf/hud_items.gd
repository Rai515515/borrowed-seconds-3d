extends Node
func _ready() -> void:
	var m: Node = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	for i in 60: await get_tree().physics_frame
	var hud := m.get_node("Hud")
	var n := 0
	for c in hud.find_children("*", "CanvasItem", true, false):
		var ci := c as CanvasItem
		if ci.is_visible_in_tree() and not (ci is Container):
			n += 1
			print("HUDITEM ", ci.get_class(), " ", ci.get_path().get_concatenated_names().replace("root/","").substr(0,60), " ", ci.modulate.a if ci is Control else 1.0, " ", (ci as Control).size if ci is Control else "")
	print("HUDITEMS ", n)
	get_tree().quit()
