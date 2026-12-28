extends Node
var fails := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		fails += 1
		print("FAIL ", label)

func step(n: int = 1) -> void:
	for i in n:
		await get_tree().physics_frame

func _ready() -> void:
	var m := (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	await step(5)
	var mc := m.get_node("MissionController") as MissionController
	var player := m.get_node("Player") as Player
	player.input.simulated = true
	mc.start_arena(0)
	await step(3)
	TimeDebt.steal(TimeDebt.seconds + TimeDebt.PURPLE_AT)
	await step(4)
	check(mc.hazards.glitch_active, "glitch active in arena")
	check(TimeDebt.glitch_radius > 0.0, "glitch registered")
	check(is_equal_approx(TimeDebt.enemy_scale_at(TimeDebt.glitch_center), 1.3), "enemy faster in zone")
	check(TimeDebt.enemy_scale_at(TimeDebt.glitch_center + Vector3.RIGHT * 10.0) == 1.0, "outside zone unchanged")
	player.input.press(&"borrow")
	await step(4)
	check(is_equal_approx(TimeDebt.enemy_scale_at(TimeDebt.glitch_center), 0.65), "borrow input composes with glitch")
	player.input.release(&"borrow")
	await step(4)
	TimeDebt.refund_debt(TimeDebt.debt)
	await step(4)
	check(not mc.hazards.glitch_active and TimeDebt.glitch_radius == 0.0, "repayment clears ring")
	TimeDebt.steal(TimeDebt.seconds + TimeDebt.PURPLE_AT)
	await step(4)
	check(mc.hazards.glitch_active, "glitch reactivates")
	mc.state = &"between"
	await step(4)
	check(not mc.hazards.glitch_active and TimeDebt.glitch_radius == 0.0, "arena exit clears ring")
	m.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	print("SIM PASS" if fails == 0 else "SIM FAIL (%d)" % fails)
	get_tree().quit(0 if fails == 0 else 1)
