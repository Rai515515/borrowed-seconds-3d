extends Node
## How movement responds, in numbers (printed as FLUID lines), with the limits it must keep.
## Run: godot --headless --fixed-fps 60 res://tests/sim/sim_fluid.tscn
var fails := 0
var p: Player
var root: Node3D

func check(ok: bool, msg: String) -> void:
	print("  ok   " if ok else "  FAIL ", msg)
	if not ok:
		fails += 1

func step(n: int = 1) -> void:
	for i in n:
		await get_tree().physics_frame

func flat() -> float:
	return Vector2(p.velocity.x, p.velocity.z).length()

func slab(size: Vector3, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	cs.shape = s
	b.add_child(cs)
	root.add_child(b)
	b.position = pos
	b.rotation = rot

func reset(pos: Vector3) -> void:
	p.input.sim_move = Vector2.ZERO
	for a in [&"attack", &"jump", &"dodge"]:
		p.input.release(a)
	p.global_position = pos
	p.velocity = Vector3.ZERO
	p.buffer.clear()
	p.last_move = null
	p.change_state(&"idle")
	p.snap_face(Vector3.FORWARD)
	await step(30)

func _ready() -> void:
	Save.reset()
	root = Node3D.new()
	add_child(root)
	slab(Vector3(40, 1, 60), Vector3(0, -0.5, 0))            # floor, top 0, z -30..30
	slab(Vector3(8, 1, 10), Vector3(0, 2.5, 20))             # ledge, top 3, z 15..25
	slab(Vector3(4, 0.25, 4), Vector3(12, 0.125, 0))         # low step 0.25 m
	slab(Vector3(4, 0.4, 14), Vector3(-12, 1.6, 0), Vector3(0.38, 0, 0))   # 22 degree ramp
	p = (load("res://player/player.tscn") as PackedScene).instantiate()
	root.add_child(p)
	p.input.simulated = true
	await step(5)
	await run()
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)

func run() -> void:
	# 1. stick to running
	await reset(Vector3(0, 0.05, 0))
	p.input.sim_move = Vector2(0, -1)
	var n := 0
	while flat() < 6.5 and n < 90:
		await step()
		n += 1
	check(n <= 12, "FLUID start: %d ms to running speed" % int(n * 16.7))
	# 2. turn round
	p.input.sim_move = Vector2(0, 1)
	n = 0
	while p.velocity.z < 6.0 and n < 90:
		await step()
		n += 1
	check(n <= 20, "FLUID turn round: %d ms to full speed the other way" % int(n * 16.7))
	# 3. dodge does not stop dead
	await reset(Vector3(0, 0.05, 10))
	p.input.sim_move = Vector2(0, -1)
	await step(20)
	p.input.tap(&"dodge")
	await step(2)
	var low := 99.0
	var dist := p.global_position.z
	for i in 40:
		low = minf(low, flat())
		await step()
	check(low >= 6.0, "FLUID dodge while running: slowest moment %.1f m/s" % low)
	# 4. jump keeps running speed
	await reset(Vector3(0, 0.05, 10))
	p.input.sim_move = Vector2(0, -1)
	await step(30)
	p.input.tap(&"jump")
	await step(20)
	check(flat() >= 6.8, "FLUID jump while running: %.1f m/s in the air" % flat())
	# 5. tap = low hop, hold = full jump
	var top: Array[float] = []
	for hold in [2, 60]:
		await reset(Vector3(0, 0.05, 0))
		p.input.press(&"jump")
		var h := 0.0
		for i in 60:
			if i == hold:
				p.input.release(&"jump")
			await step()
			h = maxf(h, p.global_position.y)
		p.input.release(&"jump")
		top.append(h)
	check(top[0] < top[1] * 0.75 and top[1] >= 1.7, "FLUID jump height: tap %.2f m, hold %.2f m" % [top[0], top[1]])
	# 6. jump pressed just after running off a ledge still counts as the ground jump
	await reset(Vector3(0, 3.05, 18))
	p.input.sim_move = Vector2(0, -1)
	n = 0
	while p.is_on_floor() and n < 200:
		await step()
		n += 1
	await step(4)
	p.input.tap(&"jump")
	await step(3)
	check(p.velocity.y > 4.0 and p.air_jumps_left == 1, "FLUID late jump off a ledge (66 ms): jumps, second jump kept (left %d)" % p.air_jumps_left)
	# 7. leaving an attack by moving
	await reset(Vector3(0, 0.05, 0))
	p.input.tap(&"attack")
	await step(3)
	p.input.sim_move = Vector2(0, -1)
	n = 0
	while flat() < 5.0 and n < 90:
		await step()
		n += 1
	check(n <= 20, "FLUID run out of a sword hit: %d ms" % int(n * 16.7))
	# 8. small steps do not stop you
	await reset(Vector3(12, 0.05, 6))
	p.input.sim_move = Vector2(0, -1)
	await step(75)
	check(p.global_position.z < 0.5, "FLUID 25 cm step: walked %s (z %.1f)" % ["over it" if p.global_position.z < 0.5 else "into it", p.global_position.z])
	# 9. running down a ramp stays on the ground
	await reset(Vector3(-12, 5.0, -5.5))
	await step(30)
	p.input.sim_move = Vector2(0, 1)
	var air := 0
	for i in 45:
		await step()
		if p.state_name == &"fall":
			air += 1
	check(air <= 2, "FLUID down a ramp: %d of 45 frames in the falling pose" % air)
	# 10. dodge spam is not a shield
	await reset(Vector3(0, 0.05, 20 - 20))
	var safe := 0
	for i in 180:
		p.input.sim_move = Vector2(0, -1 if (i / 60) % 2 == 0 else 1)
		p.input.tap(&"dodge")
		await step()
		if p.is_invulnerable():
			safe += 1
	check(safe < 90, "FLUID dodge spam: safe %d %% of the time" % int(safe / 1.8))
