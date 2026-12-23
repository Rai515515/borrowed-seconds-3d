extends SceneTree
var fails := 0

func check(ok: bool, msg: String) -> void:
	if not ok:
		fails += 1
		push_error("FAIL " + msg)

func _init() -> void:
	var s := SaveModel.new()
	check(s.chips == 0 and not s.owns("overtime") and s.value("vitality") == 100.0, "a fresh save has nothing")
	check(not s.buy("rewind_step"), "cannot buy without Chips")
	s.chips = 2000
	check(s.buy("vitality") and s.value("vitality") == 125.0 and s.chips == 1800, "attribute level 1")
	check(s.buy("vitality") and s.buy("vitality") and s.value("vitality") == 200.0, "level 3")
	check(s.price("vitality") == -1 and not s.buy("vitality"), "nothing past level 3")
	check(s.buy("rewind_step") and s.owns("rewind_step") and not s.buy("rewind_step"), "a move is bought once")
	check(s.buy("patch") and s.carried("patch") and not s.buy("patch"), "carry one of each consumable")
	check(s.use_item("patch") and not s.use_item("patch"), "used once")
	var copy := SaveModel.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	check(copy.chips == s.chips and copy.level("vitality") == 3 and copy.owns("rewind_step"), "survives saving")
	check(ShopData.grade(400.0, 4, 50.0, 0.0) == "S", "fast clean stylish clear = S")
	check(ShopData.grade(400.0, 5, 50.0, 0.0) == "SS", "the same with an SS style peak = SS")
	check(ShopData.grade(400.0, 6, 50.0, 0.0) == "SSS", "perfect = SSS")
	check(ShopData.grade(2000.0, 0, 900.0, 8.0) == "D", "slow messy clear = D")
	check(ShopData.grade(400.0, 6, 50.0, 0.0, 1) == "SS" and ShopData.grade(400.0, 6, 50.0, 0.0, 2) == "S", "falls cost rank")
	check(ShopData.payout(700, "B", 0.0)["total"] == 800, "B bonus 100")
	check(ShopData.payout(700, "B", 2.0)["total"] == 640, "10 % interest per Debt second")
	if fails == 0:
		print("unit shop ok")
	quit(1 if fails > 0 else 0)
