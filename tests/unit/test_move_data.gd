extends SceneTree
## MoveData cancel windows. Run: godot --headless --script res://tests/unit/test_move_data.gd
var fails := 0
func check(ok: bool, msg: String) -> void:
	if not ok:
		fails += 1
		print("FAIL ", msg)

func _init() -> void:
	var m: MoveData = load("res://data/moves/ground_1.tres")
	check(m.id == &"ground_1", "id loads")
	check(is_equal_approx(m.total_s(), 0.42), "total_s 0.42, got %f" % m.total_s())
	check(m.phase_at(0.0) == &"startup", "startup at 0")
	check(m.phase_at(0.10) == &"active", "active at 0.10")
	check(m.phase_at(0.30) == &"recovery", "recovery at 0.30")
	check(m.phase_at(0.50) == &"done", "done at 0.50")
	check(not m.can_cancel_at(0.10, &"ground_2"), "cannot cancel at 0.10 (before cancel_from)")
	check(m.can_cancel_at(0.20, &"ground_2"), "can cancel at 0.20")
	check(m.can_cancel_at(0.40, &"ground_2"), "can cancel at 0.40")
	check(not m.can_cancel_at(0.20, &"ground_4"), "cannot cancel into a move not in cancels_into")
	check(not m.can_cancel_at(m.total_s() + 0.7, &"ground_2"), "chain window expires after grace")
	check(not m.can_dodge_cancel_at(0.10), "dodge cannot cancel during active")
	check(m.can_dodge_cancel_at(0.16), "dodge can cancel once active ends")
	var g4: MoveData = load("res://data/moves/ground_4.tres")
	check(g4.cancels_into.is_empty(), "ground_4 ends the string")
	check(g4.knockback.length() >= 8.0, "last hit knocks back")
	var g2: MoveData = load("res://data/moves/ground_2.tres")
	check(g2.cancels_into.has(&"rush_3") and g2.cancels_into.has(&"ground_3"), "ground_2 -> ground_3 or rush_3")
	for id in [&"ground_1", &"ground_2", &"ground_3", &"ground_4", &"rush_3", &"heavy", &"launcher", &"stinger", &"air_1", &"air_2", &"air_3", &"helm_breaker"]:
		var mv: MoveData = load("res://data/moves/%s.tres" % id)
		check(mv != null and mv.id == id, "move file %s loads with matching id" % id)
	print("unit move_data: ", "ok" if fails == 0 else "%d failed" % fails)
	quit(1 if fails > 0 else 0)
