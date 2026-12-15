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
