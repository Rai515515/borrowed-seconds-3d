extends Node
## Clocker + EnemyDirector check (godot --headless --fixed-fps 60 res://tests/sim/sim_clocker.tscn):
## 6 Clockers circle a standing player for 20 s: never more than 2 attack tokens out, they do attack,
## and every strike lands >= its telegraph (wind-up) time after the wind-up started.
const ARENA := "res://levels/test/arena_m1.tscn"
var arena: Node
var player: Player
var director: EnemyDirector
var clockers: Array[Clocker] = []
var fails := 0
var frame := 0
var windups: Dictionary = {}   # instance_id -> [frame, move]
var strikes := 0
var min_margin := 99.0
var early := 0
var attacking_peak := 0

func check(ok: bool, msg: String) -> void:
	if ok:
		print("  ok   ", msg)
	else:
		fails += 1
		print("  FAIL ", msg)

func step(n: int = 1) -> void:
	for i in n:
		await get_tree().physics_frame
		frame += 1

func wait_until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await step()
	return cond.call()

func _ready() -> void:
	await run()
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)

func on_windup(m: MoveData, c: Clocker) -> void:
	windups[c.get_instance_id()] = [frame, m]

func on_strike(m: MoveData, c: Clocker) -> void:
	strikes += 1
	var w: Array = windups.get(c.get_instance_id(), [])
	if w.is_empty():
		early += 1
		return
	var elapsed := float(frame - int(w[0])) / 60.0
	min_margin = minf(min_margin, elapsed - m.startup_s)
	if elapsed < m.startup_s - 0.001:
		early += 1
		print("   early strike: %.3f s < %.3f s (%s)" % [elapsed, m.startup_s, m.id])

func run() -> void:
	print("C: 6 clockers, 20 s, token cap + telegraph time")
	arena = (load(ARENA) as PackedScene).instantiate()
	add_child(arena)
	await step(3)
	player = arena.get_node("Player")
	player.input.simulated = true
	player.health.max_health = 1000000.0
	player.health.heal_full()
	for c in arena.get_children():
		if c is Dummy:
			c.queue_free()
	director = EnemyDirector.new()
	arena.add_child(director)
	await step(2)
	var cs: PackedScene = load("res://enemies/clocker/clocker.tscn")
	for i in 6:
		var c: Clocker = cs.instantiate()
		arena.add_child(c)
		var a := TAU * float(i) / 6.0
		c.global_position = player.global_position + Vector3(sin(a), 0.05, cos(a)) * 8.0
		c.windup_started.connect(on_windup.bind(c))
		c.strike_started.connect(on_strike.bind(c))
		clockers.append(c)
	await step(2)
	for i in 20 * 60:
		await step()
		var in_attack := 0
		for c in clockers:
			if c.state_name in [&"windup", &"strike"]:
				in_attack += 1
		attacking_peak = maxi(attacking_peak, in_attack)
		if director.tokens_out() > 2:
			check(false, "more than 2 tokens out at frame %d" % frame)
			break
	check(director.peak_tokens <= 2, "peak attack tokens <= 2 (got %d)" % director.peak_tokens)
	check(director.peak_tokens >= 1, "tokens were used at all (peak %d, %d grants)" % [director.peak_tokens, director.grants])
	check(attacking_peak <= 2, "never more than 2 clockers winding up/striking at once (peak %d)" % attacking_peak)
	check(strikes >= 4, "clockers attacked (%d strikes in 20 s)" % strikes)
	check(early == 0, "no strike came earlier than its telegraph time (min margin %.3f s)" % min_margin)
	var min_d := 99.0
	for c in clockers:
		min_d = minf(min_d, c.global_position.distance_to(player.global_position))
	check(true, "closest clocker now %.1f m, player hp %.0f/1e6 taken" % [min_d, 1000000.0 - player.health.current])
	await tick_and_slowmo(cs)

func launch_info() -> HitInfo:
	var i := HitInfo.new()
	i.damage = 10.0
	i.launch_height = 2.6
	i.hitstop_s = 0.0
	i.source = player
	return i

func fresh_clocker(cs: PackedScene, pos: Vector3) -> Clocker:
	var c: Clocker = cs.instantiate()
	arena.add_child(c)
	c.global_position = pos
	await step(3)
	return c

func tick_and_slowmo(cs: PackedScene) -> void:
	print("D: Tick keeps a launched Clocker floating; slow-mo slows Clockers")
	for c in clockers:
		c.queue_free()
	clockers.clear()
	director.max_tokens = 0 # nobody attacks while we measure
	await step(5)
	player.global_position = Vector3(0, 0.05, 4)
	player.snap_face(Vector3(0, 0, -1))
	# control: launched, no shots
	var a := await fresh_clocker(cs, Vector3(0, 0.05, -2))
	a.warp_left = 0.0
	a.receive_hit(launch_info())
	await wait_until(func() -> bool: return a.state_name == &"knockdown", 400)
	var control := a.air_time_total
	a.queue_free()
	await step(5)
	# with Tick spam (lock-on aims at it)
	var b := await fresh_clocker(cs, Vector3(0, 0.05, -2))
	b.warp_left = 0.0
	player.input.tap(&"lock_on")
	await step(3)
	check(player.lock_target == b, "lock-on picks the clocker")
	var hp0 := b.health.current
	b.receive_hit(launch_info())
	var hp1 := b.health.current
	player.input.press(&"gun")
	var shots0 := player.shots_fired
	await wait_until(func() -> bool: return b.state_name == &"knockdown" or b.state_name == &"dead", 600)
	player.input.release(&"gun")
	var with_tick := b.air_time_total
	check(with_tick > control + 0.5, "Tick keeps it floating longer (%.2f s vs %.2f s without)" % [with_tick, control])
	check(player.shots_fired - shots0 >= 5, "Tick fired %d shots" % (player.shots_fired - shots0))
	var dmg := hp1 - b.health.current
	check(dmg >= Player.TICK_DAMAGE and fmod(dmg, Player.TICK_DAMAGE * 0.5) < 0.01 or b.state_name == &"dead", "each Tick pulse dealt full or half charge damage (total %.0f)" % dmg)
	check(b.hits_taken > 1, "hits registered on the Clocker (%d)" % b.hits_taken)
	b.queue_free()
	player.set_lock(null)
	# slow-mo: wind-up takes twice as long at world_scale 0.5
	director.max_tokens = 2
	var c := await fresh_clocker(cs, Vector3(0, 0.05, 1.0)) # 3 m from the player: it can attack at once
	c.warp_left = 0.0
	var rec := {"f0": -1, "f1": -1, "mv": null}   # (lambdas copy plain locals, so use a Dictionary)
	c.windup_started.connect(func(m: MoveData) -> void:
		if rec["f0"] < 0:
			rec["f0"] = frame
			rec["mv"] = m)
	c.strike_started.connect(func(_m: MoveData) -> void:
		if rec["f1"] < 0:
			rec["f1"] = frame)
	TimeDebt.world_scale = 0.5
	await wait_until(func() -> bool: return rec["f1"] > 0, 900)
	TimeDebt.world_scale = 1.0
	var f0: int = rec["f0"]
	var f1: int = rec["f1"]
	var mv: MoveData = rec["mv"]
	var secs := float(f1 - f0) / 60.0
	check(f1 > 0 and mv != null and secs >= mv.startup_s * 1.9, "at 0.5x world speed the wind-up takes ~2x longer (%.2f s for a %.2f s telegraph)" % [secs, mv.startup_s if mv != null else -1.0])
