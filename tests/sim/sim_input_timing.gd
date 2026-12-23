extends Node
## Input-timing sim (Playtest 1, bug 2). With a lock-on target, "back + attack" must give the LAUNCHER and
## "forward + attack" the STINGER however the body faces, with up to 150 ms between the stick and the button
## (how people really press keys). Direction is judged against the lock target, not the body's facing.
## Run: godot --headless --fixed-fps 60 res://tests/sim/sim_input_timing.tscn
var fails := 0
func check(ok: bool, msg: String) -> void:
	print("  ok   " if ok else "  FAIL ", msg)
	if not ok: fails += 1
func step(n: int = 1) -> void:
	for i in n: await get_tree().physics_frame
func _ready() -> void:
	var a := (load("res://levels/test/arena_m1.tscn") as PackedScene).instantiate()
	add_child(a)
	await step(5)
	var p := a.get_node("Player") as Player
	p.input.simulated = true
	var d: Node3D
	for n in get_tree().get_nodes_in_group("targetable"):
		d = n
		break
	for want in [["launcher", Vector2(0, 1)], ["stinger", Vector2(0, -1)]]:
		for face in ["toward", "side", "away"]:
			for k in [0, 3, 6, 9]:
				p.input.sim_move = Vector2.ZERO
				await step(40)
				p.global_position = d.global_position + Vector3(0, 0.05, 2.3)
				p.velocity = Vector3.ZERO
				p.change_state(&"idle")
				p.last_move = null
				var tow := d.global_position - p.global_position
				tow.y = 0
				var f := tow
				if face == "side": f = tow.rotated(Vector3.UP, PI / 2)
				if face == "away": f = -tow
				p.snap_face(f)
				(d.get_node("Health") as HealthComponent).heal_full()   # the test hits it 24 times
				p.set_lock(d)
				await step(45)   # camera settles behind the player, looking at the target
				p.input.sim_move = want[1]
				await step(k)
				p.input.tap(&"attack")
				await step(4)
				var got := String(p.current_move_id) if p.state_name == &"attack" else String(p.state_name)
				check(got == want[0], "%s, facing %s, %d ms between stick and button -> %s" % [want[0], face, int(k * 1000.0 / 60.0), got])
				p.input.sim_move = Vector2.ZERO
				await step(60)
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
