extends Node
## Phase 7 in the real game: overclock, heal, bought moves, pickups, pause and shop.
var fails := 0
var m: Node
var mc: MissionController
var player: Player

func check(ok: bool, msg: String) -> void:
	print("  ok   " if ok else "  FAIL ", msg)
	if not ok:
		fails += 1

func step(n: int = 1) -> void:
	for i in n:
		await get_tree().physics_frame

func foe(type: String, ahead: float) -> Clocker:
	var c := mc.spawner.spawn_enemy(type, player.global_position + Vector3(0, 0, -ahead), false)
	c.warp_left = 0.0
	c.attack_cooldown = 999.0
	return c

func clear() -> void:
	mc.spawner.clear_all()
	for n in mc.spawner.enemy_root.get_children():
		n.queue_free()
	player.set_lock(null)
	for a in [&"borrow", &"heal", &"gun", &"attack"]:
		player.input.release(a)
	player.change_state(&"idle")
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(0, 0.1, 12)
	player.snap_face(Vector3(0, 0, -1))
	TimeDebt.reset_run()

func _ready() -> void:
	Save.reset()
	m = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	mc = m.get_node("MissionController")
	player = m.get_node("Player")
	player.input.simulated = true
	await step(20)
	clear()

	# Heavy by really holding the button
	clear()
	var wall := foe("bailiff", 1.8)
	await step(3)
	player.input.press(&"attack")
	var heavy := false
	for i in 60:
		await step()
		heavy = heavy or player.current_move_id == &"heavy"
	player.input.release(&"attack")
	check(heavy and wall.breaks == 1, "hold J = Heavy, and it breaks the Bailiff's guard (heavy %s)" % heavy)
	await step(40)
	clear()
	player.input.tap(&"attack")
	await step(40)
	check(player.current_move_id == &"ground_1", "  a tap stays a light swing")
	await step(30)

	# Overclock
	player.input.press(&"borrow")
	await step(60)
	check(TimeDebt.world_scale == 0.5 and TimeDebt.seconds < 9.1 and TimeDebt.seconds > 8.8, "holding E: enemies at half speed, 1 Second/s (%.2f left)" % TimeDebt.seconds)
	player.input.release(&"borrow")
	await step(3)
	check(TimeDebt.world_scale == 1.0, "release: normal speed")

	# Heal
	clear()
	player.health.damage(40.0)
	player.input.press(&"heal")
	await step(75)
	check(player.health.current == 85.0 and TimeDebt.seconds == 7.0, "hold F 1 s: +25 HP for 3 Seconds (hp %.0f)" % player.health.current)
	player.input.release(&"heal")

	# Gating: nothing bought = no air dodge
	clear()
	player.input.tap(&"jump")
	await step(12)
	player.input.tap(&"dodge")
	await step(3)
	check(player.state_name != &"dodge", "no air dodge before buying Rewind Step")
	await step(60)

	# buy everything
	Save.model.chips = 100000
	for id in ShopData.ATTRIBUTES:
		for i in 3:
			Save.model.buy(id)
	for id in ShopData.MOVES:
		Save.model.buy(id)
	player.apply_loadout()
	check(player.health.max_health == 200.0 and player.tick_mag == 12 and player.damage_mult == 1.3, "attributes reach the player")

	clear()
	player.input.tap(&"jump")
	await step(12)
	player.input.tap(&"dodge")
	await step(3)
	check(player.state_name == &"dodge" and player.air_dodged, "Rewind Step: dodge in the air")
	for i in 40:
		await step()
		if player.state_name != &"dodge":
			break
	check(not player.is_on_floor() and not player.can_dodge(), "  once per jump")
	await step(60)

	clear()
	var front := foe("clocker", 1.6)
	var behind := foe("clocker", -1.6)
	await step(3)
	player.input.tap(&"attack")
	await step(14)
	player.input.press(&"attack")
	var spun := false
	for i in 90:
		await step()
		spun = spun or player.current_move_id == &"second_hand"
	check(spun and behind.health.current < behind.health.max_health, "Second Hand hits the enemy behind (spun %s)" % spun)
	check(TimeDebt.seconds < 10.0, "  and costs a Second")

	clear()
	var far := foe("clocker", 7.0)
	await step(3)
	player.set_lock(far)
	player.input.press(&"gun")
	await step(70)
	player.input.release(&"gun")
	check(is_instance_valid(far) and far.global_position.distance_to(player.global_position) < 2.6 if far.is_alive() else false,
		"Collect Call yanks a light enemy in")

	clear()
	var tank := foe("bailiff", 2.0)
	tank.health.max_health = 1000.0
	tank.health.current = 1000.0
	await step(3)
	player.set_lock(tank)
	player.input.press(&"borrow")
	await step(5)
	player.input.tap(&"attack")
	var flurry := false
	for i in 100:
		await step()
		flurry = flurry or player.current_move_id == &"overtime"
	player.input.release(&"borrow")
	check(flurry and tank.health.current <= 1000.0 - 55.0, "Overtime flurry (dealt %.0f)" % (1000.0 - tank.health.current))

	clear()
	var dummy := foe("clocker", 7.0)
	await step(3)
	player.set_lock(dummy)
	player.shots_left = 1
	player.fire_cd = 0.0
	var pulses := player.shots_fired
	player.input.press(&"gun")
	await step(25)
	check(player.shots_fired - pulses >= 3 and player.fire_cd <= Player.TICK_INTERVAL, "charge cycle keeps the Tick stream continuous")
	check(player.shots_left > 0 and player.shots_left <= player.tick_mag, "charge cycle safely wraps")
	player.input.release(&"gun")

	# pickups and timed power-ups
	clear()
	player.health.damage(50.0)
	var hp := player.health.current
	Pickup.spawn(m, player.global_position + Vector3(2.0, 0, 0), "health")
	await step(60)
	check(player.health.current == hp + 12.0, "health shard is pulled in: +12")
	mc.loot.collect("rush")
	check(player.attack_speed == 1.25 and StyleMeter.decay_mult == 0.5, "Rush Hour speeds attacks, slows style decay")
	mc.arena_cleared.emit(0)
	check(player.attack_speed == 1.0 and mc.loot.active.is_empty(), "  and ends when the arena is cleared")
	var before := mc.loot.earned
	var c := foe("clocker", 3.0)
	await step(3)
	c.debug_kill()
	await step(3)
	check(mc.loot.earned == before + c.data.chips and c.data.chips > 0, "a Clocker pays Chips")

	# pause and shop
	var menu := PauseMenu.open(mc)
	await get_tree().process_frame
	check(get_tree().paused, "Esc menu pauses")
	menu.close()
	check(not get_tree().paused, "  and resumes")
	Save.reset()
	Save.model.chips = 500
	var shop := Shop.open(mc)
	await get_tree().process_frame
	shop.purchase("vitality")
	shop.show_tab(1)
	shop.purchase("rewind_step")
	check(Save.model.chips == 0 and Save.model.level("vitality") == 1 and Save.model.owns("rewind_step"), "buying in the shop")
	shop.close()
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
