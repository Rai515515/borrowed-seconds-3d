extends Node
## Measurement tool (not a pass/fail test): bots fight every encounter of the campaign with real hits, no cheats.
## godot --headless --fixed-fps 60 res://tools/review/fight_bot.tscn -- --bot=ground --fights=1,2:0,boss8,job:rats
## bots: spam (attack only), ground (dodge + combos + Borrow), air (dodge + LAUNCH/SLAM), kite (run + Tick beam).
## One "FIGHT" line per arena / boss. The bots are crude on purpose: compare builds with them, do not read them as players.
const MAX_S := 150.0
const REACT_S := 0.22   # a wind-up must have been visible this long before the bot answers it

var bot := "ground"
var m: Node
var mc: MissionController
var p: Player
var rng := RandomNumberGenerator.new()
var _atk_cd := 0.0
var _dodge_cd := 0.0
var _seen: Dictionary = {}     # enemy id -> seconds in wind-up
var _special_t := 0.0
var _stuck_t := 0.0
var _last_pos := Vector3.ZERO
var _side := 1.0
var deaths := 0
var dmg_in := 0.0
var perfects := 0

func _ready() -> void:
	var list := ""
	var sd := 11
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bot="):
			bot = a.substr(6)
		elif a.begins_with("--fights="):
			list = a.substr(9)
		elif a.begins_with("--seed="):
			sd = int(a.substr(7))
	Save.persist = false
	TalkScene.fast = true
	Events.hit_landed.connect(func(_a: Node, t: Node, d: float) -> void:
		if t == p:
			dmg_in += d)
	Events.perfect_dodge.connect(func() -> void: perfects += 1)
	Events.player_died.connect(func() -> void: deaths += 1)
	for f in (list.split(",", false) if list != "" else PackedStringArray(all_fights())):
		seed(sd)
		rng.seed = sd
		await fight(f)
	get_tree().quit()

static func all_fights() -> Array:
	var out: Array = []
	for id in Campaign.ORDER:
		var w := load("res://data/waves/mission_%02d.tres" % int(id)) as MissionWaves
		for a in w.arenas.size():
			if not (w.arenas[a] as Array).is_empty() or a == w.hold_arena:
				out.append("%s:%d" % [id, a])
		if id in ["1", "4", "5", "8", "10", "12"]:
			out.append("boss%s" % id)
	for j in Jobs.LIST:
		if Jobs.LIST[j]["kind"] == "fight":
			out.append("job:%s" % j)
	return out

func step(n: int = 1) -> void:
	for i in n:
		await get_tree().physics_frame
		var t := get_tree().get_first_node_in_group("talk_scene") as TalkScene
		if t != null and not t.done:
			t.skip()

func fight(f: String) -> void:
	Save.reset()
	get_tree().paused = false
	var id := f.get_slice(":", 0).trim_prefix("boss")
	var arena := 0
	var path := "res://levels/missions/mission_%02d.tscn" % int(id)
	var boss := f.begins_with("boss")
	var job := f.begins_with("job:")
	if job:
		var j := f.substr(4)
		get_tree().root.set_meta("job_id", j)
		path = "res://levels/missions/job.tscn"
	elif not boss:
		arena = int(f.get_slice(":", 1))
	if m != null:
		m.queue_free()
		await step(4)
	m = (load(path) as PackedScene).instantiate()
	add_child(m)
	await step(8)
	mc = m.get_node("MissionController")
	p = m.get_node("Player")
	p.input.simulated = true
	if not job and int(id) >= 2 and Campaign.number(id) >= Campaign.number("3"):
		pass   # default blade loadout everywhere: no bought upgrades, so nothing hides a weak base kit
	if boss:
		arena = mc.arena_count - 1
	if arena > 0:
		mc.next_arena = arena
	var z := mc.zones[arena].global_position
	p.global_position = Vector3(z.x, mc.floor_y(z + Vector3(0, 1, 0)) + 0.05, z.z)
	p.velocity = Vector3.ZERO
	await step(2)
	if boss:
		mc.state = &"arena"
		mc.current_arena = arena
		p.spawn_transform = p.global_transform
		mc.story.start_boss()
	elif mc.state != &"arena":
		mc.start_arena(arena)
	deaths = 0
	dmg_in = 0.0
	perfects = 0
	_seen.clear()
	var frames := 0
	var won := false
	var borrowed0 := TimeDebt.borrowed
	while frames < int(MAX_S * 60):
		await step()
		frames += 1
		_think(1.0 / 60.0)
		if boss:
			won = mc.story.boss_beaten
		else:
			won = mc.state != &"arena" or mc.current_arena != arena or (not mc.spawner.running and mc.spawner.alive.is_empty() and frames > 300)
		if won or deaths >= 3:
			break
	_release()
	var left := mc.spawner.alive.size()
	var boss_hp := -1.0
	if boss and mc.story.boss != null and is_instance_valid(mc.story.boss):
		boss_hp = mc.story.boss.health.current / mc.story.boss.health.max_health
	print("FIGHT bot=%s id=%s won=%d t=%.1f dmg=%.0f deaths=%d borrowed=%.1f perfect=%d left=%d boss_hp=%.2f" % [
		bot, f, int(won), frames / 60.0, dmg_in, deaths, TimeDebt.borrowed - borrowed0, perfects, left, boss_hp])

func _release() -> void:
	for a in [&"attack", &"gun", &"borrow", &"jump"]:
		p.input.release(a)
	p.input.sim_move = Vector2.ZERO
	p.special_up()

func _walk(dir: Vector3) -> void:
	if dir.length() < 0.05:
		p.input.sim_move = Vector2.ZERO
		return
	var local := dir.normalized().rotated(Vector3.UP, -p.camera_yaw())
	p.input.sim_move = Vector2(local.x, local.z)

func _targets() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for n in get_tree().get_nodes_in_group("targetable"):
		var t := n as Node3D
		if t != null and (not t.has_method("is_alive") or t.is_alive()) and not t is Courier and t.global_position.distance_to(p.global_position) < 40.0:
			out.append(t)
	return out

## The nearest wind-up (or orb) that is about to land on him, as a direction from him; ZERO = nothing to answer.
func _threat(delta: float) -> Vector3:
	for n in get_tree().get_nodes_in_group("clockers"):
		var e := n as Clocker
		if e == null or not e.is_alive():
			continue
		var k := e.get_instance_id()
		if e.state_name != &"windup":
			if e.state_name != &"strike":
				_seen.erase(k)
			continue
		_seen[k] = float(_seen.get(k, 0.0)) + delta
		var mv: MoveData = e.state.get("move")
		if mv == null:
			continue
		var left := mv.startup_s - float(e.state.get("t"))
		var to := e.global_position - p.global_position
		var reach := mv.radius + 1.0 if mv.radius > 0.0 else (14.0 if mv.shots > 0 else maxf(3.0, mv.lunge_speed * mv.active_s + 1.8))
		if left < 0.14 and float(_seen[k]) >= REACT_S and Vector2(to.x, to.z).length() < reach:
			return to
	for o in get_tree().get_nodes_in_group("orbs"):
		var orb := o as Node3D
		if orb != null and orb.global_position.distance_to(p.global_position + Vector3.UP) < 3.2:
			return orb.global_position - p.global_position
	return Vector3.ZERO

func _think(delta: float) -> void:
	_atk_cd -= delta
	_dodge_cd -= delta
	if p.state_name == &"dead":
		_release()
		return
	var ts := _targets()
	var best: Node3D
	var bd := INF
	for t in ts:
		var d := t.global_position.distance_to(p.global_position)
		if d < bd:
			bd = d
			best = t
	if best == null:
		_release()
		return
	var to := best.global_position - p.global_position
	var flat := Vector3(to.x, 0, to.z)
	var dist := flat.length()
	# stuck on a prop: walk round it
	_stuck_t += delta
	if _stuck_t > 0.8:
		if p.global_position.distance_to(_last_pos) < 0.5 and dist > 2.5:
			_side = -_side
		_stuck_t = 0.0
		_last_pos = p.global_position
	var threat := _threat(delta) if bot != "spam" else Vector3.ZERO
	if bot == "kite":
		p.input.press(&"gun") if not p.input.held(&"gun") else null
		var away := -flat
		if dist < 7.0:
			_walk(away.rotated(Vector3.UP, 1.0 * _side))
		elif dist > 14.0:
			_walk(flat)
		else:
			_walk(flat.cross(Vector3.UP) * _side)
		if threat != Vector3.ZERO and _dodge_cd <= 0.0:
			_walk(threat.cross(Vector3.UP) * _side)
			p.input.tap(&"dodge")
			_dodge_cd = 0.5
		return
	if threat != Vector3.ZERO and _dodge_cd <= 0.0 and rng.randf() < 0.9:
		_walk(threat.cross(Vector3.UP) * _side)
		p.input.tap(&"dodge")
		p.input.release(&"attack")
		p.special_up()
		_dodge_cd = 0.55
		return
	if p.state_name == &"dodge":
		return
	var crowd := 0
	for t in ts:
		if t.global_position.distance_to(p.global_position) < 5.0:
			crowd += 1
	if bot != "spam":
		if crowd >= 3 and TimeDebt.seconds > 3.0:
			p.input.press(&"borrow") if not p.input.held(&"borrow") else null
		elif p.input.held(&"borrow") and (crowd < 2 or TimeDebt.seconds < 1.0):
			p.input.release(&"borrow")
		if p.health.current < 40.0 and crowd == 0:
			p.input.press(&"heal")
	if dist > 2.3 and p.is_on_floor():
		var side := flat.cross(Vector3.UP) * _side * (0.9 if _stuck_t > 0.4 and p.global_position.distance_to(_last_pos) < 0.2 else 0.0)
		_walk(flat.normalized() + side.normalized() if side.length() > 0.01 else flat)
		if dist > 4.0:
			return
	else:
		_walk(flat if dist > 1.4 else Vector3.ZERO)
	var e := best as Clocker
	if bot == "air":
		_special_t -= delta
		if p.is_on_floor():
			if e != null and e.data.poise <= 0.0 and not e is Bailiff and e.state_name != &"knockdown" and dist < 3.2 and _special_t <= 0.0:
				p.special_down()
				_special_t = 1.4
				return
			if _special_t > 0.9:
				return   # holding: follow him up
		else:
			p.special_up() if _special_t < 0.9 else null
			if _atk_cd <= 0.0:
				if e != null and _special_t < 0.5:
					p.special_down()
				else:
					p.input.tap(&"attack")
				_atk_cd = 0.18
			return
	if _atk_cd <= 0.0:
		var guard := e is Bailiff and (e as Bailiff).guard_up()
		if bot != "spam" and guard:
			p.input.press(&"attack")
			_atk_cd = 0.9
			get_tree().create_timer(0.6, false, true).timeout.connect(func() -> void:
				if is_instance_valid(p):
					p.input.release(&"attack"))
		else:
			p.input.tap(&"attack")
			_atk_cd = 0.2
