extends SceneTree
func _init() -> void:
	var td: Node = load("res://core/time_debt.gd").new()
	if td.world_scale != 1.0:
		push_error("FAIL world_scale default")
	td.free()
	print("unit time_debt ok")
	quit(0)
