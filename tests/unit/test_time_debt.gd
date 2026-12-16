extends SceneTree
var fails := 0

func check(ok: bool, msg: String) -> void:
	if not ok:
		fails += 1
		push_error("FAIL " + msg)

func _init() -> void:
	var td: Node = load("res://core/time_debt.gd").new()
	check(td.world_scale == 1.0, "world_scale default")
	td.reset_run(10.0, 10.0)
	td.set_overclock(true)
	check(td.world_scale == 0.5, "overclock halves enemy time")
	td.tick(4.0)
	check(is_equal_approx(td.seconds, 6.0) and td.debt == 0.0, "drains 1 Second per second")
	td.tick(8.0)
	check(td.seconds == 0.0 and is_equal_approx(td.debt, 2.0), "then runs into Debt")
	var noticed := [0]
	td.collector_noticed.connect(func() -> void: noticed[0] += 1)
	td.tick(20.0)
	check(is_equal_approx(td.debt, 10.0), "Debt never passes the Credit Line")
	check(noticed[0] == 1, "the Collector notices once")
	check(not td.overclock and td.world_scale == 1.0, "overclock ends when there is nothing left to borrow")
	td.earn(4.0)
	check(is_equal_approx(td.debt, 6.0) and td.seconds == 0.0, "earnings repay Debt first")
	td.earn(9.0)
	check(td.debt == 0.0 and is_equal_approx(td.seconds, 3.0), "the rest fills the bar")
	td.earn(100.0)
	check(td.seconds == 10.0, "the bar has a maximum")
	td.steal(12.0)
	check(td.seconds == 0.0 and is_equal_approx(td.debt, 2.0), "stolen Seconds become Debt")
	td.refund_debt(1.0)
	check(is_equal_approx(td.debt, 1.0), "perfect dodge refunds Debt")
	td.reset_run(14.0, 12.0)
	td.slow_mo(0.5, 1.0)
	check(td.world_scale == 0.5, "perfect dodge slow-mo")
	td.tick(1.1)
	check(td.world_scale == 1.0, "slow-mo ends")
	td.free()
	if fails == 0:
		print("unit time_debt ok")
	quit(1 if fails > 0 else 0)
