extends SceneTree
## Variety rule: spamming one move stays <= B; varied moves reach S. Hit drops 2 ranks. Decay works.
var fails := 0
func check(ok: bool, msg: String) -> void:
	if not ok:
		fails += 1
		print("FAIL ", msg)

func _init() -> void:
	var sm: Node = load("res://core/style_meter.gd").new()
	# repeats: 3rd use of the same move inside the last 6 is worth x0.15
	check(is_equal_approx(sm.add_hit(&"launcher", 25.0), 25.0), "1st launcher full")
	check(is_equal_approx(sm.add_hit(&"launcher", 25.0), 25.0), "2nd launcher full")
	check(is_equal_approx(sm.add_hit(&"launcher", 25.0), 3.75), "3rd launcher x0.15")
	# spam one move 3 hits/s for 90 s
	sm.reset()
	var best_spam := 0
	for i in 90 * 30:
		if i % 10 == 0:
			sm.add_hit(&"launcher", 25.0)
		sm.advance(1.0 / 30.0)
		best_spam = maxi(best_spam, sm.rank_index)
	check(best_spam <= 2, "spam stays <= B (best rank index %d)" % best_spam)
	# varied moves at the same hit rate
	sm.reset()
	var ids: Array[StringName] = [&"ground_1", &"ground_2", &"ground_3", &"ground_4", &"launcher", &"air_1", &"air_2", &"air_3", &"helm_breaker", &"stinger", &"heavy", &"rush_3"]
	var pts: Array[float] = [10, 12, 12, 30, 25, 12, 12, 25, 40, 25, 40, 35]
	var best_var := 0
	for i in 60 * 30:
		if i % 10 == 0:
			var k := (i / 10) % ids.size()
			sm.add_hit(ids[k], pts[k])
		sm.advance(1.0 / 30.0)
		best_var = maxi(best_var, sm.rank_index)
	check(best_var >= 4, "varied moves reach S (best rank index %d)" % best_var)
	# a hit drops 2 ranks
	sm.reset()
	sm.points = 720.0
	sm._update_rank()
	check(sm.rank() == "S", "S at 720")
	sm.player_hit()
	check(sm.rank() == "B", "hit drops S -> B (2 ranks), got %s" % sm.rank())
	# decay is faster at higher ranks
	check(sm.DECAY[6] > sm.DECAY[1], "decay rises with rank")
	sm.reset()
	sm.points = 300.0
	sm._update_rank()
	sm.advance(2.0)
	check(is_equal_approx(sm.points, 280.0), "B decays 10/s (got %.1f)" % sm.points)
	sm.reset()
	check(is_equal_approx(sm.add_hit(&"air_1", 12.0, true), 18.0), "air hits x1.5")
	sm.reset()
	sm.add_hit(&"launcher", 25.0)
	sm.add_hit(&"air_1", 12.0, true)
	var before: float = sm.points
	sm.add_hit(&"helm_breaker", 40.0, true)
	check(is_equal_approx(sm.points - before, 60.0 + 60.0), "launcher > air > helm breaker chain +60")
	sm.reset()
	sm.add_hit(&"ground_1", 10.0)
	before = sm.points
	sm.add_hit(&"helm_breaker", 40.0, true)
	check(is_equal_approx(sm.points - before, 60.0), "no chain bonus without the launcher")
	sm.add_bonus(sm.PERFECT_DODGE_BONUS)
	check(sm.PERFECT_DODGE_BONUS == 40.0 and sm.GUARD_BREAK_BONUS == 50.0, "bonus values")
	sm.free()
	if fails == 0:
		print("unit style_meter ok")
	quit(1 if fails > 0 else 0)
