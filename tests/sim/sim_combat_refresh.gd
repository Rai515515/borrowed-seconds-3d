extends Node
## Reproduce the owner-facing combat changes with hand-timed button presses.
const ARENA = preload("res://levels/test/arena_m1.tscn")
const DUMMY = preload("res://enemies/dummy/dummy.tscn")
const TS := preload("res://data/touch/touch_settings.gd")
var a: Node
var p: Player
var fails := 0

func step(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func check(ok: bool, why: String) -> void:
	print("  ok   " if ok else "  FAIL ", why)
	if not ok:
		fails += 1

func target(at: Vector3) -> Dummy:
	var e := DUMMY.instantiate() as Dummy
	e.auto_swing = false
	a.add_child(e)
	e.global_position = at
	e.spawn_pos = at
	return e

func clear_targets() -> void:
	for n in get_tree().get_nodes_in_group("targetable"):
		n.queue_free()
	p.input.release(&"gun")
	p.input.release(&"attack")
	p.input.release(&"borrow")
	p.input.sim_move = Vector2.ZERO
	p.set_lock(null)
	p.change_state(&"idle")
	p.buffer.clear()
	p.last_move = null
	p.velocity = Vector3.ZERO
	p.global_position = Vector3(0, 0.05, 0)
	p.snap_face(Vector3.FORWARD)
	TimeDebt.reset_run()
	await step(20)

func set_assist(on: bool) -> void:
	# The integration branch has the settings key; support this isolated test worktree too.
	var d: Dictionary = TS.to_dict()
	d["aim_assist"] = on
	TS.from_dict(d)
	Save.model.touch["aim_assist"] = on

func _ready() -> void:
	Save.reset()
	a = ARENA.instantiate()
	add_child(a)
	await step(6)
	p = a.get_node("Player") as Player
	p.input.simulated = true
	await clear_targets()
	set_assist(true)
	var left := target(Vector3(-1.0, 0.05, -1.7))
	var right := target(Vector3(1.0, 0.05, -1.7))
	await step(6)
	p.snap_face(Vector3.BACK)
	p.input.tap(&"attack")
	await step(24)
	check(left.hits_taken == 1 and right.hits_taken == 1, "one assisted sword sweep refocuses and damages both foes exactly once")
	check(p.lock_target == null, "soft targeting does not take camera lock ownership")

	await clear_targets()
	var manual_blade := target(Vector3(2.0, 0.05, 0))
	await step(6)
	set_assist(false)
	p.input.tap(&"attack")
	await step(28)
	check(manual_blade.hits_taken == 0, "manual sword never seeks a target on its own")
	set_assist(true)
	await clear_targets()
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4, 3, 0.22)
	cs.shape = shape
	wall.add_child(cs)
	a.add_child(wall)
	wall.global_position = Vector3(0, 1.5, -0.85)
	var occluded := target(Vector3(0, 0.05, -1.8))
	await step(6)
	p.input.tap(&"attack")
	await step(30)
	check(occluded.hits_taken == 0, "sword sweep cannot cleave through world walls")
	p.set_lock(occluded)
	p.input.press(&"gun")
	await step(20)
	p.input.release(&"gun")
	await step(3)
	check(occluded.hits_taken == 0, "even explicit lock does not shoot through world walls")
	wall.queue_free()

	await clear_targets()
	var chain := target(Vector3(0, 0.05, -1.7))
	await step(6)
	var seen: Array[StringName] = []
	p.state_changed.connect(func(_s: StringName) -> void:
		if p.state_name == &"attack":
			seen.append(p.current_move_id))
	# Early taps (one of them during hit-stop) must be remembered through the active window.
	p.input.tap(&"attack")
	for beat in 3:
		await step(12)
		p.input.tap(&"attack")
	await step(70)
	check(seen.has(&"ground_1") and seen.has(&"ground_2") and seen.has(&"ground_3") and seen.has(&"ground_4"), "four fast human-style taps form the entire chain: %s" % str(seen))

	await clear_targets()
	var side := target(Vector3(6.0, 0.05, 0))
	await step(6)
	p.snap_face(Vector3.FORWARD)
	set_assist(false)
	var hp0 := side.health.current
	p.input.press(&"gun")
	await step(25)
	p.input.release(&"gun")
	await step(3)
	check(side.health.current == hp0, "manual aim does not bend toward a side target")
	set_assist(true)
	var before := p.shots_fired
	p.input.press(&"gun")
	await step(80)
	check(side.health.current < hp0, "assisted stream acquires a side target without camera lock")
	check(p.shots_fired - before >= 9, "continuous pulses cross charge cycles without reload gaps")
	check(is_instance_valid(p._beam) and p._beam.visible, "one reusable visible laser mesh while holding")
	p.input.release(&"gun")
	await step(3)
	check(not p._beam.visible, "release hides the beam immediately")
	var reassigned := target(Vector3(-6, 0.05, 0))
	await step(6)
	var kill := HitInfo.new()
	kill.damage = 1000.0
	kill.no_flinch = true
	side.receive_hit(kill)
	await step(6)
	p.input.press(&"gun")
	await step(20)
	p.input.release(&"gun")
	await step(3)
	check(reassigned.hits_taken > 0, "stream reacquires the next live enemy after a target dies")

	await clear_targets()
	var f := target(Vector3(0, 0.05, -2.0))
	var b := target(Vector3(0, 0.05, 2.5))
	await step(6)
	p.input.press(&"borrow")
	p.input.press(&"attack")
	await step(70)
	check(seen.has(&"clock_break"), "hold Borrow + Attack starts Clock Break")
	check(f.hits_taken > 0 and b.hits_taken > 0, "Clock Break affects its nearby crowd including behind")
	var breaks := seen.count(&"clock_break")
	p.input.release(&"attack")
	await step(50)
	p.input.press(&"attack")
	await step(60)
	check(seen.count(&"clock_break") == breaks, "special is limited to once per Borrow hold")
	p.input.release(&"attack")
	# Reaching the credit limit drops Overclock temporarily. New earnings must
	# not authorize a second Special while the same Borrow finger is still held.
	TimeDebt.seconds = 0.0
	TimeDebt.debt = TimeDebt.credit_line
	await step(8)
	check(not TimeDebt.overclock, "overclock drops at exhausted credit")
	TimeDebt.earn(6.0)
	await step(30)
	check(TimeDebt.overclock and p.input.held(&"borrow"), "earning time resumes still-held Borrow")
	p.input.press(&"attack")
	await step(70)
	check(seen.count(&"clock_break") == breaks, "credit-cap recovery cannot retrigger Special without a new Borrow press")
	p.input.release(&"attack")
	p.input.release(&"borrow")
	await step(5)
	# If Borrow drains the remaining credit while a Heal is charging, the game
	# cannot pay the full cost at the end and must not grant the heal for free.
	await clear_targets()
	p.health.current = 30.0
	TimeDebt.seconds = 0.0
	TimeDebt.debt = TimeDebt.credit_line - 3.2
	p.input.press(&"heal")
	p.input.press(&"borrow")
	await step(75)
	p.input.release(&"heal")
	p.input.release(&"borrow")
	check(is_equal_approx(p.health.current, 30.0), "heal rechecks full credit cost before spending")
	set_assist(true)
	print("SIM ", "PASS combat refresh" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
