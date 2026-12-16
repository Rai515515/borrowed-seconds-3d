extends Node
## Pinger rules. godot --headless --fixed-fps 60 res://tests/sim/sim_pinger.tscn
var fails := 0
var player: Player
var p: Pinger

func check(ok: bool, msg: String) -> void:
	print("  ok   " if ok else "  FAIL ", msg)
	if not ok:
		fails += 1

func step(n: int = 1) -> void:
	for i in n:
		await get_tree().physics_frame

func tick_hit() -> void:
	var i := HitInfo.new()
	i.damage = 5.0
	i.move_id = &"tick"
	i.source = player
	i.hitstop_s = 0.0
	p.receive_hit(i)

func orbs() -> Array:
	return get_tree().get_nodes_in_group("orbs")

func _ready() -> void:
	var a := (load("res://levels/test/arena_m1.tscn") as PackedScene).instantiate()
	add_child(a)
	await step(5)
	for n in get_tree().get_nodes_in_group("targetable"):
		n.queue_free()
	player = a.get_node("Player")
	player.input.simulated = true
	player.health.max_health = 1000.0
	player.health.heal_full()
	p = (load("res://enemies/pinger/pinger.tscn") as PackedScene).instantiate()
	a.add_child(p)
	p.global_position = player.global_position + Vector3(0, 0, -9)
	p.warp_in(0.1)
	await step(30)
	var h := p.global_position.y + 0.95 - p.floor_y
	check(absf(h - 2.6) < 0.4, "hovers about 2.6 m up (%.2f)" % h)

	p.attack_cooldown = 0.0
	p.change_state(&"windup", {"move": p.data.swipe})
	await step(45)   # 0.75 s
	check(orbs().is_empty(), "no orb before the 0.8 s charge ends")
	await step(6)
	check(orbs().size() == 1, "orb fires after the charge (%d)" % orbs().size())
	var before := player.health.current
	await step(120)
	check(player.health.current == before - p.data.swipe.damage, "a standing player is hit")

	# slash it back
	p.health.heal_full()
	p.change_state(&"windup", {"move": p.data.swipe})
	await step(50)
	var swung := false
	var hp := p.health.current
	for i in 200:
		if not orbs().is_empty() and not swung:
			var o := orbs()[0] as Orb
			var d := o.global_position.distance_to(player.global_position + Vector3(0, 1, 0))
			if d < 2.6:
				player.snap_face(o.global_position - player.global_position)
				player.input.tap(&"attack")
				swung = true
		p.attack_cooldown = 9.0
		await step()
	check(swung and p.health.current <= hp - 30.0, "a slashed orb flies back and damages the drone (%.0f -> %.0f)" % [hp, p.health.current])

	p.health.heal_full()
	p.change_state(&"circle")
	await step(30)
	tick_hit()
	check(p.state_name != &"knockdown", "one Tick keeps it flying")
	tick_hit()
	check(p.state_name == &"knockdown", "two Ticks knock it down")
	await step(60)
	check(p.is_on_floor(), "  it lands")
	await step(120)
	check(p.state_name != &"knockdown", "  and takes off again after about 2 s")
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
