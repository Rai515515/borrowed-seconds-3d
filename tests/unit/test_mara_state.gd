extends SceneTree
const R := preload("res://levels/hub/mara_rules.gd")
## Mara (STORY): steady at debt 0-4, flicker at 5-9, silent at 10 (the max debt = the credit line).
## With a bigger credit line from the shop the same rule scales: flicker from half, silent at the max.
var fails := 0

func check(ok: bool, msg: String) -> void:
	if not ok:
		fails += 1
		push_error("FAIL " + msg)

func _init() -> void:
	for d in [0.0, 0.5, 2.0, 4.0, 4.9]:
		check(R.state_for_debt(d, 10.0) == R.STEADY, "debt %.1f is steady" % d)
	for d in [5.0, 5.5, 7.0, 9.0, 9.9]:
		check(R.state_for_debt(d, 10.0) == R.FLICKER, "debt %.1f flickers" % d)
	check(R.state_for_debt(10.0, 10.0) == R.SILENT, "debt 10 is silent")
	check(R.state_for_debt(9.9995, 10.0) == R.SILENT, "debt at the cap (float noise) is silent")
	check(R.state_for_debt(11.0, 10.0) == R.SILENT, "over the cap stays silent")
	check(R.state_for_debt(5.0, 12.0) == R.STEADY, "credit line 12: debt 5 still steady")
	check(R.state_for_debt(6.0, 12.0) == R.FLICKER, "credit line 12: flicker from 6")
	check(R.state_for_debt(12.0, 12.0) == R.SILENT, "credit line 12: silent at 12")
	if fails == 0:
		print("unit mara_state ok")
	quit(1 if fails > 0 else 0)
