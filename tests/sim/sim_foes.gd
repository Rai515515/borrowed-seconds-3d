extends Node

# Godot 4.7.2: compiling a Clocker subclass before Clocker itself leaves scripts loaded at exit. Load the base first.
const _LOAD_BASE_FIRST := preload("res://enemies/clocker/clocker.gd")
## Every new enemy, elites and the three act bosses, on a flat floor: they attack, their special thing happens, they can die.
var fails: Array[String] = []
var player: Player
var root3: Node3D

func ok(c: bool, what: String) -> void:
	if not c:
		fails.append(what)
		print("  FAIL ", what)

func wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _ready() -> void:
	var floor_b := StaticBody3D.new()
	floor_b.collision_layer = CombatConsts.L_WORLD
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(80, 1, 80)
	cs.shape = bs
	cs.position.y = -0.5
	floor_b.add_child(cs)
	add_child(floor_b)
	var dir := EnemyDirector.new()
	add_child(dir)
	player = (load("res://player/player.tscn") as PackedScene).instantiate()
	add_child(player)
	await wait(5)
	var sp := WaveSpawner.new()
	add_child(sp)
	sp.enemy_root = Node3D.new()
	add_child(sp.enemy_root)
	sp.player = player
	for type in ["deckhand", "harpooner", "ticker", "mender", "skipper", "lancer", "cuckoo", "clocker+", "deckhand+"]:
		player.global_position = Vector3.ZERO
		player.health.heal_full()
		var e := sp.spawn_enemy(type, Vector3(0, 0, -7), false)
		var mate: Clocker = null
		if type == "mender":
			mate = sp.spawn_enemy("clocker", Vector3(3, 0, -9), false)
			await wait(40)
			mate.health.current = 30.0
		var hurt := false
		var acted := false
		var skipped := false
		for i in 900:
			await get_tree().physics_frame
			if player.health.current < player.health.max_health - 0.1:
				hurt = true
			player.health.current = maxf(player.health.current, 50.0)
			if not is_instance_valid(e):
				break
			if e is Mender and (e as Mender).heals > 0:
				acted = true
				break
			if e is Skipper and (e as Skipper).skips > 0:
				skipped = true
			if hurt and type != "mender":
				break
		ok(hurt or type == "mender", type + " never hurt a player who stands still")
		if type == "mender":
			ok(acted, "mender repaired nobody")
		if type == "skipper":
			ok(skipped, "skipper never skipped")
		if is_instance_valid(e) and e.is_alive():
			if type.ends_with("+"):
				ok(e.elite and is_equal_approx(e.health.max_health, e.data.max_hp * 2.0), type + " must retain double the rebalanced base health")
			e.debug_kill()
			await wait(5)
			ok(not is_instance_valid(e) or not e.is_alive(), type + " would not die")
		for n in sp.enemy_root.get_children():
			n.queue_free()
		await wait(20)
	# a dying Ticker hurts its friends, not the player
	player.global_position = Vector3(0, 0, 12)
	var t := sp.spawn_enemy("ticker", Vector3(0, 0, -10), false)
	var f := sp.spawn_enemy("clocker", Vector3(1.5, 0, -10), false)
	await wait(40)
	f.global_position = t.global_position + Vector3(1.5, 0, 0)
	var before := f.health.current
	t.debug_kill()
	await wait(3)
	ok(not is_instance_valid(f) or f.health.current < before, "ticker blast did not hurt its friend")
	for n in sp.enemy_root.get_children():
		n.queue_free()
	await wait(20)
	# bosses: every attack of their kit runs through
	for id in ["harbourmaster", "foreman", "echo"]:
		var b := (load("res://enemies/bosses/%s.tscn" % id) as PackedScene).instantiate() as ActBoss
		sp.enemy_root.add_child(b)
		b.centre = Vector3.ZERO
		b.global_position = Vector3(0, 0.05, -5)
		player.global_position = Vector3.ZERO
		await wait(10)
		var seen: Dictionary = {}
		for ph in [1, 2, 3]:
			b.phase = ph
			for a in ActBoss.KITS[id][ph]:
				if seen.has(a):
					continue
				seen[a] = true
				player.global_position = b.global_position + b.facing() * 2.2 + Vector3(0, 0.02, 0)
				player.velocity = Vector3.ZERO
				b.forced_attack = a
				b.start_attack_named(a)
				var guard := 0
				while b.state_name != &"circle" and guard < 500:
					guard += 1
					player.health.current = 100.0
					await get_tree().physics_frame
				ok(guard < 500, "%s %s never ends" % [id, a])
		var hp0 := player.health.max_health
		ok(hp0 > 0.0 and seen.size() >= 6, id + " knows too few attacks")
		b.debug_kill()
		await wait(80)
		ok(not is_instance_valid(b) or not b.is_alive(), id + " would not die")
	print("SIM PASS" if fails.is_empty() else "SIM FAIL %d" % fails.size())
	get_tree().quit(0 if fails.is_empty() else 1)
