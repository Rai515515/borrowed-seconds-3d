extends Node3D

func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 2, 0)
	cam.current = true
	await get_tree().process_frame
	var zero_depth := cam.global_position + Vector3.RIGHT
	var behind := cam.global_position + Vector3.BACK
	var front := cam.global_position + Vector3.FORWARD * 3.0
	var pass_guard := not PopText.can_project(cam, zero_depth) and not PopText.can_project(cam, behind) and PopText.can_project(cam, front)
	PopText.spawn(self, zero_depth, "AT PLANE", Color.WHITE)
	PopText.spawn(self, behind, "BEHIND", Color.WHITE)
	PopText.spawn(self, front, "FRONT", Color.WHITE)
	await get_tree().process_frame
	var live: Array = get_meta("pop_live", [])
	var valid := live.size() == 3 and PopText.screen_rect(live[0], cam) == Rect2() and PopText.screen_rect(live[2], cam).has_area()
	print("SIM PASS" if pass_guard and valid else "SIM FAIL: projection guard")
	get_tree().quit(0 if pass_guard and valid else 1)
