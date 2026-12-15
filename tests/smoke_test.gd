extends SceneTree
## Run: godot --headless --script res://tests/smoke_test.gd
func _init() -> void:
	for a in ["Events", "GameState", "TimeDebt", "StyleMeter", "HitStop", "Save"]:
		if not root.has_node(a):
			push_error("FAIL missing autoload " + a)
			quit(1)
			return
	print("smoke ok")
	quit(0)
