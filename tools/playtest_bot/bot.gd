extends Node
## Playtest bot (dev tool, not shipped). Written by the Claude Duet channel for Playtest 1. Plays mission_01 through PlayerInput.simulated
## like a decent human: lock-on, strings, launcher juggles with Tick, stinger, heavy, reaction dodges.
## Writes telemetry to user://bot_report.json and prints EVENT lines (with frame numbers) for screenshots.
const DT := 1.0 / 60.0
@export var skill_dodge_chance: float = 0.75   # how often it reacts to a telegraph at all
@export var reaction_jitter: float = 0.06      # s, gaussian on dodge timing
@export var max_time_s: float = 600.0
@export var seed_value: int = 7

var m: Node
var mc: MissionController
var sp: WaveSpawner
var player: Player
var inp: PlayerInput
var hud: Hud
var frame: int = 0
var tsec: float = 0.0
var lp: LevelPath             # missions 2-5: walk paths round gaps and pits
var script_q: Array = []      # [frame_at, callable]
var busy_until: int = 0
var dodged_windups: Dictionary = {}
var ignored_windups: Dictionary = {}
var planned_dodge: Dictionary = {}   # windup instance id -> real seconds-to-hit to dodge at
var rep := {
	"deaths": 0, "damage_taken": 0.0, "hits_by_move": {}, "dmg_by_move": {}, "perfect_dodges": 0,
	"dodges": 0, "arena_times": [], "arena_damage": [], "arena_deaths": [], "best_rank": "D",
	"rank_time": {}, "intent_mismatch": [], "stuck_player_s": 0.0, "events": [], "clocker_attacks": 0,
	"clocker_fell": 0, "enemy_stuck_reports": [], "mission_clear": false, "clear_stats": {},
	"hits_taken_by": {"clocker_swipe": 0, "clocker_lunge": 0}, "dodge_then_hit": 0, "launch_juggles": 0,
	"max_air_hits": 0, "lock_switches": 0, "kills": 0, "wave_log": [], "time_no_enemy_near": 0.0,
}
var arena_t0: float = 0.0
var arena_dmg0: float = 0.0
var arena_deaths0: int = 0
var last_hp: float = 100.0
var _stuck_t: float = 0.0
var _last_pos: Vector3
var combo_n: int = 0
var demo_done := {"string": false, "juggle": false, "dodge": false}
var air_hits_this_launch: int = 0
var enemy_track: Dictionary = {}   # id -> [last_pos, still_time, born_t]
var last_dodge_frame: int = -999
var expected_move: StringName = &""
var expected_at: int = -1
var escape_until: int = 0
var escape_dir: Vector3 = Vector3.ZERO
# Explicit player personas; only the bot changes tactics, never the game's rules.
const PROFILES := ["balanced", "novice", "careful", "borrower", "brawler"]
var profile: String = "balanced"
var _last_ui_frame := -100
var _last_weapon_frame := -100
var _weapon_switches := 0
var _borrow_frames := 0
var _ending_films: Dictionary = {}


func ev(name: String, extra: String = "") -> void:
	var line := "EVENT f=%d t=%.2f %s %s" % [frame, tsec, name, extra]
	print(line)
	rep["events"].append(line)

func _ready() -> void:
	# env overrides: BOT_DODGE (0..1 reaction chance), BOT_JITTER (s), BOT_SEED, BOT_MAXT (game seconds)
	if OS.get_environment("BOT_DODGE") != "": skill_dodge_chance = float(OS.get_environment("BOT_DODGE"))
	if OS.get_environment("BOT_JITTER") != "": reaction_jitter = float(OS.get_environment("BOT_JITTER"))
	if OS.get_environment("BOT_SEED") != "": seed_value = int(OS.get_environment("BOT_SEED"))
	if OS.get_environment("BOT_MAXT") != "": max_time_s = float(OS.get_environment("BOT_MAXT"))
	var style := OS.get_environment("BOT_STYLE")
	if PROFILES.has(style):
		profile = style
	elif style != "":
		push_error("Unknown BOT_STYLE: " + style)
		get_tree().quit(2)
		return
	rep["profile"] = profile
	rep["seed"] = seed_value
	rep["dodge_chance"] = skill_dodge_chance
	rep["reaction_jitter"] = reaction_jitter
	seed(seed_value)
	# The bot must see ending controls while the mission itself is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -200
	process_priority = -200
	var which := OS.get_environment("BOT_MISSION") if OS.get_environment("BOT_MISSION") != "" else "1"
	if which != "1" or OS.get_environment("BOT_SAVE") != "":
		_loadout(Campaign.number(which))
	m = (load("res://levels/missions/mission_%02d.tscn" % int(which)) as PackedScene).instantiate()
	m.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(m)
	mc = m.get_node("MissionController")
	sp = m.get_node("WaveSpawner")
	player = m.get_node("Player")
	hud = m.get_node("Hud")
	inp = player.input
	inp.simulated = true
	if which != "1":
		lp = LevelPath.build(mc)
	_last_pos = player.global_position
	Events.perfect_dodge.connect(func() -> void:
		rep["perfect_dodges"] += 1
		ev("PERFECT_DODGE"))
	Events.hit_landed.connect(_on_hit)
	Events.player_died.connect(func() -> void:
		rep["deaths"] += 1
		ev("PLAYER_DIED", "arena=%d" % mc.current_arena))
	Events.enemy_died.connect(func(_e: Node) -> void: rep["kills"] += 1)
	mc.arena_started.connect(func(a: int) -> void:
		arena_t0 = tsec
		arena_dmg0 = rep["damage_taken"]
		arena_deaths0 = rep["deaths"]
		ev("ARENA_START", str(a + 1)))
	mc.arena_cleared.connect(func(a: int) -> void:
		rep["arena_times"].append(snappedf(tsec - arena_t0, 0.1))
		rep["arena_damage"].append(rep["damage_taken"] - arena_dmg0)
		rep["arena_deaths"].append(rep["deaths"] - arena_deaths0)
		ev("ARENA_CLEAR", str(a + 1)))
	mc.mission_cleared.connect(func(s: Dictionary) -> void:
		rep["mission_clear"] = true
		rep["clear_stats"] = s
		rep["boss_attacks"] = mc.story.boss.attack_log.size() if is_instance_valid(mc.story.boss) else -1
		ev("MISSION_CLEAR", str(s)))
	sp.wave_started.connect(func(a: int, w: int, c: int) -> void:
		rep["wave_log"].append([a + 1, w + 1, c, snappedf(tsec, 0.1)])
		ev("WAVE", "a%d w%d n%d" % [a + 1, w + 1, c]))
	StyleMeter.rank_changed.connect(func(r: String) -> void:
		if StyleMeter.RANKS.find(r) > StyleMeter.RANKS.find(String(rep["best_rank"])):
			rep["best_rank"] = r
			ev("RANK_UP", r))

func _on_hit(src: Node, target: Node, dmg: float) -> void:
	if target == player:
		rep["damage_taken"] += dmg
		var mid := "?"
		if src is Clocker:
			var mv0 := _move_of(src as Clocker)
			if mv0 != null:
				mid = String(mv0.id)
		rep["hits_taken_by"][mid] = int(rep["hits_taken_by"].get(mid, 0)) + 1
		if frame - last_dodge_frame < 40:
			rep["dodge_then_hit"] += 1
		ev("PLAYER_HIT", "%s dmg=%d hp=%d" % [mid, dmg, player.health.current])
	elif src == player:
		var id := String(player.current_move_id) if player.state_name == &"attack" else "tick"
		if player.state_name != &"attack" and dmg != Player.TICK_DAMAGE:
			id = String(player.current_move_id)
		if dmg == Player.TICK_DAMAGE:
			id = "tick"
		rep["hits_by_move"][id] = int(rep["hits_by_move"].get(id, 0)) + 1
		rep["dmg_by_move"][id] = float(rep["dmg_by_move"].get(id, 0.0)) + dmg
		if target is Clocker and not (target as Clocker).is_on_floor() and id != "tick":
			air_hits_this_launch += 1
			rep["max_air_hits"] = maxi(rep["max_air_hits"], air_hits_this_launch)

## What a player who bought about two shop items per mission would own by then.
func _loadout(mission: int) -> void:
	Save.reset()
	if OS.get_environment("BOT_SAVE") != "":
		_campaign_save()
		return
	var buys := ["vitality", "edge", "reserve", "vitality", "edge", "tickmag", "vitality", "edge", "reserve"]
	for i in mini((mission - 1) * 2, buys.size()):
		Save.model.chips = 9999
		Save.model.buy(buys[i])
	Save.model.chips = 0
	if mission > 3:
		Save.model.moves["gauntlets"] = true
		Save.model.moves["rewind_dash"] = true

# ---------------- input helpers ----------------
func world_to_stick(d: Vector3) -> Vector2:
	d.y = 0
	if d.length() < 0.01:
		return Vector2.ZERO
	var local := d.normalized().rotated(Vector3.UP, -player.camera_yaw())
	return Vector2(local.x, local.z)

func at(delay_frames: int, f: Callable) -> void:
	script_q.append([frame + delay_frames, f])

func run_queue() -> void:
	var keep: Array = []
	for e in script_q:
		if e[0] <= frame:
			(e[1] as Callable).call()
		else:
			keep.append(e)
	script_q = keep

# ---------------- world queries ----------------
func clockers() -> Array[Clocker]:
	var out: Array[Clocker] = []
	for n in get_tree().get_nodes_in_group("clockers"):
		var c := n as Clocker
		if c != null and c.is_alive():
			out.append(c)
	return out

func nearest(cs: Array[Clocker]) -> Clocker:
	var best: Clocker
	var bd := INF
	for c in cs:
		var d := c.global_position.distance_to(player.global_position)
		if d < bd:
			bd = d
			best = c
	return best

func flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

# ---------------- main loop ----------------
func _physics_process(_d: float) -> void:
	frame += 1
	tsec = frame * DT
	if mc.mission_id == "5" and mc.state == &"final_clear":
		rep["final_boss_defeated"] = true
	if tsec > max_time_s or bool(rep["mission_clear"]):
		if bool(rep["mission_clear"]) and not rep.has("_end_frame"):
			rep["_end_frame"] = frame
		if tsec > max_time_s or frame - int(rep.get("_end_frame", frame)) > 150:
			finish()
		inp.sim_move = Vector2.ZERO
		inp.release(&"borrow")
		return
	if get_tree().paused or mc.state == &"done":
		# Never force the mission state or the save clear. Advance the actual
		# focused game controls, films and credits using a real keyboard event.
		inp.sim_move = Vector2.ZERO
		inp.release(&"borrow")
		if mc.mission_id == "5":
			_ending_input()
		return
	_track()
	run_queue()
	if player.state_name == &"dead":
		inp.sim_move = Vector2.ZERO
		script_q.clear()
		for a in [&"attack", &"gun", &"lock_on", &"borrow", &"heal"]:
			inp.release(a)
		return
	_update_profile_input()
	if _maybe_dodge():
		return
	if _boss_floor() or _heal():
		return
	if frame < busy_until:
		return
	if _profile_weapon():
		return
	var cs := clockers()
	if mc.state != &"arena" and _chase_courier():
		return
	# alley ambushes are fought too
	var close := cs.filter(func(c: Clocker) -> bool: return not (c is Courier) and flat_dist(c.global_position, player.global_position) < 11.0)
	var fight := (mc.state == &"arena" and not cs.is_empty()) or (mc.state == &"between" and not close.is_empty())
	if is_instance_valid(mc.story.boss) and mc.story.boss is Regent and (mc.story.boss as Regent).linked():
		for l in (mc.story.boss as Regent).links:
			if is_instance_valid(l) and l.is_alive():
				_smash(l)
				return
	if fight:
		_fight(cs)
	elif mc.state == &"arena" and mc.pieces.pending(mc.current_arena) != null:
		_smash(mc.pieces.pending(mc.current_arena))
	else:
		_travel()

func _key_accept() -> void:
	var press := InputEventKey.new()
	press.keycode = KEY_ENTER
	press.pressed = true
	Input.parse_input_event(press)
	var release := InputEventKey.new()
	release.keycode = KEY_ENTER
	release.pressed = false
	Input.parse_input_event(release)

func _ending_input() -> void:
	if frame - _last_ui_frame < 30:
		return
	for c in mc.get_children():
		if c.is_queued_for_deletion():
			continue
		if c is MemoryPlayer and c.running:
			_ending_films[c.scene_file_path] = true
			if c.t >= MemoryPlayer.SKIP_GUARD_S:
				_last_ui_frame = frame
				_key_accept()
			return
		if c is RootConsole:
			# The game's chosen/default focus is "original voluntary transfer",
			# then "no more lending". This uses the GUI's normal accept action.
			_last_ui_frame = frame
			_key_accept()
			return
		if c is Credits and c.t > 0.5:
			_last_ui_frame = frame
			_key_accept()
			return

func _update_profile_input() -> void:
	# Only the indebted persona holds Borrow. Everyone else saves time for
	# healing and unlocked moves, rather than directly changing TimeDebt.
	var want := profile == "borrower" and mc.state == &"arena" and not clockers().is_empty()
	if want:
		_borrow_frames += 1
		if not inp.held(&"borrow"):
			inp.press(&"borrow")
	else:
		inp.release(&"borrow")

func _profile_weapon() -> bool:
	if profile != "brawler" or not player.owns("gauntlets") or player.weapon_locked:
		return false
	# Prefer fists after acquiring them, but switch back for bosses requiring
	# reliable range. Both changes are actual simulated SWITCH input.
	var target := nearest(clockers())
	var wants: StringName = &"blade" if target != null and (target is Collector or target is Regent or target is ActBoss) else &"gauntlets"
	if player.weapon != wants and player.state_name != &"attack" and frame - _last_weapon_frame > 20:
		inp.tap(&"weapon_switch")
		_last_weapon_frame = frame
		_weapon_switches += 1
		busy_until = frame + 3
		return true
	return false

func _track() -> void:
	var r := StyleMeter.rank()
	rep["rank_time"][r] = float(rep["rank_time"].get(r, 0.0)) + DT
	# player stuck detection (wants to move, barely moves)
	if inp.sim_move.length() > 0.5 and player.state_name in [&"run", &"idle"]:
		if player.global_position.distance_to(_last_pos) < 0.02:
			_stuck_t += DT
			rep["stuck_player_s"] += DT
			if is_equal_approx(_stuck_t, 1.5):
				ev("PLAYER_STUCK", str(player.global_position))
		else:
			_stuck_t = 0.0
	_last_pos = player.global_position
	if player.is_on_floor():
		air_hits_this_launch = 0
	if player.global_position.y < -4.0:
		ev("PLAYER_FELL_OUT", str(player.global_position))
	for c in clockers():
		var id := c.get_instance_id()
		if not enemy_track.has(id):
			enemy_track[id] = [c.global_position, 0.0, tsec, false]
		var e: Array = enemy_track[id]
		if c.global_position.y < -3.0 and not e[3]:
			e[3] = true
			rep["clocker_fell"] += 1
			ev("CLOCKER_FELL", str(c.global_position))
		if c.global_position.distance_to(e[0]) < 0.01 and c.state_name in [&"circle", &"approach"]:
			e[1] += DT
			if is_equal_approx(fmod(e[1], 5.0), 0.0) or (e[1] > 5.0 and e[1] - DT < 5.0):
				rep["enemy_stuck_reports"].append([snappedf(tsec, 0.1), str(c.global_position), String(c.state_name)])
				ev("CLOCKER_STUCK", "%s %s" % [c.global_position, c.state_name])
		else:
			e[1] = 0.0
		e[0] = c.global_position
		if c.state_name == &"windup" and c.state.get("t") < DT * 1.5:
			rep["clocker_attacks"] += 1

func _move_of(c: Clocker) -> MoveData:
	if c is Collector:
		return (c as Collector).move
	return c.state.get("move") if c.state != null else null

func _dodge(away: Vector3) -> void:
	var side := away.cross(Vector3.UP).normalized() * (1.0 if randf() < 0.5 else -1.0)
	inp.sim_move = world_to_stick(side + away.normalized() * 0.3)
	inp.tap(&"dodge")
	inp.release(&"attack")
	last_dodge_frame = frame
	rep["dodges"] += 1
	script_q.clear()
	busy_until = frame + 20

func _maybe_dodge() -> bool:
	var ws := TimeDebt.world_scale
	# incoming shots
	for n in get_tree().get_nodes_in_group("orbs"):
		var o := n as Orb
		if o == null:
			var bomb := n as CuckooBomb
			if bomb != null and bomb.t > 0.35 and flat_dist(bomb.to, player.global_position) < bomb.radius + 0.3 and not dodged_windups.has(bomb):
				dodged_windups[bomb] = true
				_dodge(player.global_position - bomb.to)
				return true
			continue
		var id := "orb_%d" % o.get_instance_id()
		if ignored_windups.has(id) or dodged_windups.has(id):
			continue
		var rel := player.global_position + Vector3(0, 1.0, 0) - o.global_position
		if rel.length() < 2.6 and o.dir.dot(rel.normalized()) > 0.5:
			if randf() > skill_dodge_chance:
				ignored_windups[id] = true
				continue
			dodged_windups[id] = true
			_dodge(Vector3(rel.x, 0, rel.z))
			return true
	for c in clockers():
		if c.state_name != &"windup":
			continue
		var st = c.state
		var mv := _move_of(c)
		if mv == null or c is Pinger or mv.id == &"collector_midnight" or mv.id in [&"collector_tally", &"pawnbroker_coins", &"pawnbroker_freeze", &"boss_quake", &"boss_wave", &"boss_shots"]:
			continue
		var key := "%d_%d" % [c.get_instance_id(), c.attacks_started]
		if dodged_windups.has(key) or ignored_windups.has(key):
			continue
		var reach := maxf(3.2, mv.radius + 1.0) if mv.lunge_speed <= 0.0 else 8.5
		if c is Regent:
			reach = 6.3 if mv.id == &"pawnbroker_sweep" else 5.0
		if mv.id == &"boss_sweep":
			reach = 6.0
		if flat_dist(c.global_position, player.global_position) > reach:
			continue
		if not planned_dodge.has(key):
			if randf() > skill_dodge_chance:
				ignored_windups[key] = true
				continue
			# human-ish: aim to press ~0.08 s before the hit, +- jitter
			planned_dodge[key] = 0.08 + randfn(0.0, reaction_jitter)
		var to_hit_real: float = (mv.startup_s - float(st.get("t"))) / maxf(ws, 0.01)
		if to_hit_real <= float(planned_dodge[key]):
			dodged_windups[key] = true
			if mv.id in [&"pawnbroker_sweep", &"boss_sweep"]:
				inp.tap(&"jump")
				return true
			_dodge(player.global_position - c.global_position)
			if not demo_done["dodge"]:
				demo_done["dodge"] = true
				ev("DEMO_DODGE_TRY", "move=%s" % mv.id)
			return true
	return false

# ---------------- special fights ----------------
## Midnight: read the lit wedges on the floor and walk to the nearest dark one.
func _boss_floor() -> bool:
	if _tide():
		return true
	var b := mc.story.boss
	if is_instance_valid(b) and b is ActBoss and b.state_name in [&"windup", &"strike"] and skill_dodge_chance > 0.4:
		var r0 := flat_dist(player.global_position, b.global_position)
		var tt: float = b.state.get("t")
		if b.attack_name == "quake":
			var idx := 0 if r0 < 4.5 else (1 if r0 < 9.0 else 2)
			var left := (b.move.startup_s - tt if b.state_name == &"windup" else -tt) + idx * ActBoss.QUAKE_STEP
			if left < 0.17 and left > 0.05 and player.is_on_floor():
				inp.tap(&"jump")
				return true
		elif b.attack_name == "wave" and b.state_name == &"windup":
			var rel0 := player.global_position - b.global_position
			var side: Vector3 = (b as ActBoss)._aim.cross(Vector3.UP)
			var x := rel0.dot(side)
			var gap := 2.2 * signf(x if absf(x) > 0.1 else 1.0)
			if absf(x) < 4.0 and absf(x - gap) > 0.35:
				inp.release(&"attack")
				script_q.clear()
				inp.sim_move = world_to_stick(side * (gap - x))
				return true
	if b == null or not is_instance_valid(b) or b.attack_name != "midnight" or b.state_name not in [&"windup", &"strike"]:
		return false
	var rel := player.global_position - b.global_position
	var mine := b.wedge_of(player.global_position)
	var goal_i := mine
	for off in [0, 1, -1, 2, -2, 3, -3]:
		var i := posmod(mine + off, 12)
		if not b.wedges.has(i):
			goal_i = i
			break
	var a := (goal_i + 0.5) * TAU / 12.0
	var r := clampf(Vector2(rel.x, rel.z).length(), 3.0, 7.0)
	var goal := b.global_position + Vector3(-sin(a), 0, -cos(a)) * r
	inp.release(&"attack")
	inp.release(&"gun")
	script_q.clear()
	inp.sim_move = world_to_stick(goal - player.global_position) if flat_dist(goal, player.global_position) > 0.4 else Vector2.ZERO
	return true

## The bank floods: get on the nearest desk and stay there.
func _tide() -> bool:
	if mc.hazards == null or mc.hazards.phase == &"calm" or skill_dodge_chance < 0.3 or not mc.level is ActLevel:
		return false
	var best := Vector3.INF
	for q in (mc.level as ActLevel).refuges:
		if best == Vector3.INF or flat_dist(q, player.global_position) < flat_dist(best, player.global_position):
			best = q
	if best == Vector3.INF or flat_dist(best, player.global_position) < 1.3:
		return false
	inp.release(&"attack")
	script_q.clear()
	inp.sim_move = world_to_stick(_along(best) if lp != null else best - player.global_position)
	return true

func _heal() -> bool:
	var threshold := 0.45
	if profile == "novice": threshold = 0.30
	elif profile == "careful": threshold = 0.65
	elif profile == "borrower": threshold = 0.35
	var want := player.health.current < player.health.max_health * threshold and TimeDebt.can_spend(3.0) and TimeDebt.debt < 4.0
	var near := nearest(clockers())
	if not want or (near != null and flat_dist(near.global_position, player.global_position) < 4.5):
		inp.release(&"heal")
		return false
	if not inp.held(&"heal") or (player.heal_t < 0.0 and frame % 30 == 0):
		inp.press(&"heal")
	inp.sim_move = Vector2.ZERO
	return true

func _chase_courier() -> bool:
	var c := mc.story.courier
	if c == null or not is_instance_valid(c) or not c.is_alive() or not c.running_away:
		return false
	if player.lock_target != c:
		player.set_lock(c)
	inp.press(&"gun")
	inp.sim_move = world_to_stick(_along(c.global_position) if lp != null else avoid(c.global_position - player.global_position))
	return true

## Walk to a relay / pod and hit it.
func _smash(t: MissionTarget) -> void:
	inp.release(&"gun")
	if flat_dist(t.global_position, player.global_position) > 2.0:
		inp.sim_move = world_to_stick(_along(t.global_position))
		return
	if player.lock_target != t:
		player.set_lock(t)
	inp.sim_move = Vector2.ZERO
	for i in 4:
		at(i * 12, func() -> void: inp.tap(&"attack"))
	busy_until = frame + 60

## Direction of the next corner on the walk path to `goal`.
func _along(goal: Vector3) -> Vector3:
	var path := lp.path(player.global_position, goal)
	for q in path:
		if flat_dist(q, player.global_position) > 0.45:
			return q - player.global_position
	return goal - player.global_position

# ---------------- travel between arenas ----------------
func _travel() -> void:
	for a in [&"attack", &"gun"]:
		inp.release(a)
	if player.lock_target != null:
		player.set_lock(null)   # a person holds Q to let go
	var goal: Vector3
	match mc.state:
		&"between":
			goal = (mc.level.get_node("arena_%02d_zone" % (mc.next_arena + 1)) as Node3D).global_position
		&"final_clear":
			goal = (mc.level.get_node("mission_end") as Node3D).global_position
		_:
			# arena running but between waves: drift to centre
			goal = (mc.level.get_node("arena_%02d_zone" % (mc.current_arena + 1)) as Node3D).global_position
			if flat_dist(goal, player.global_position) < 3.0:
				inp.sim_move = Vector2.ZERO
				return
	if lp != null:
		if mc.level.has_node("lift_centre") and mc.pieces.lift_state < 2:
			goal = (mc.level.get_node("lift_centre") as Node3D).global_position
		if _stuck_t > 0.6:
			escape_until = frame + 30
			escape_dir = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
			_stuck_t = 0.0
		inp.sim_move = world_to_stick(escape_dir if frame < escape_until else _along(goal))
		return
	# hug x = 0 through the alleys (the level is a straight line along -Z)
	var p := player.global_position
	var dir := Vector3(goal.x - p.x, 0, goal.z - p.z)
	if absf(p.x) > 1.0 and absf(goal.z - p.z) > 3.0:
		dir = Vector3(-p.x, 0, signf(goal.z - p.z) * 2.0)
	if _stuck_t > 0.35:
		escape_until = frame + 35
		escape_dir = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
		_stuck_t = 0.0
	if frame < escape_until:
		inp.sim_move = world_to_stick(escape_dir)
		return
	inp.sim_move = world_to_stick(avoid(dir))

## Steer round props like a person would (raycast fan at knee height).
func avoid(dir: Vector3) -> Vector3:
	dir.y = 0
	if dir.length() < 0.01:
		return dir
	dir = dir.normalized()
	var space := player.get_world_3d().direct_space_state
	var o := player.global_position + Vector3(0, 0.35, 0)
	for ang in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		var dd := dir.rotated(Vector3.UP, ang)
		var q := PhysicsRayQueryParameters3D.create(o, o + dd * 1.8, CombatConsts.L_WORLD)
		if space.intersect_ray(q).is_empty():
			return dd
	return dir

# ---------------- fighting ----------------
func _fight(cs: Array[Clocker]) -> void:
	var tgt: Clocker = player.lock_target as Clocker if is_instance_valid(player.lock_target) else null
	var near := nearest(cs)
	if tgt == null or not tgt.is_alive():
		if near != null and flat_dist(near.global_position, player.global_position) < 16.0:
			if player.lock_target != null:
				player.set_lock(null) # drop dead lock (re-lock next frame)
			else:
				inp.tap(&"lock_on")
				rep["lock_switches"] += 1
			busy_until = frame + 2
			inp.sim_move = world_to_stick(near.global_position - player.global_position)
			return
		tgt = near
	if tgt == null:
		return
	# re-target if something else is much closer (humans do this)
	if near != tgt and flat_dist(near.global_position, player.global_position) + 4.0 < flat_dist(tgt.global_position, player.global_position):
		player.set_lock(null)
		busy_until = frame + 2
		return
	var to := tgt.global_position - player.global_position
	var d := flat_dist(tgt.global_position, player.global_position)
	if tgt is Ticker and d > 2.4 and tgt.state_name != &"windup":
		inp.sim_move = world_to_stick(-to) if d < 5.0 else Vector2.ZERO
		inp.press(&"gun")
		return
	if tgt is Pinger and tgt.state_name != &"knockdown" and tgt.state_name != &"down":
		# shoot the drone down; with a wall in the way a person walks to the doorway first
		var sight := PhysicsRayQueryParameters3D.create(player.global_position + Vector3(0, 1.4, 0), tgt.global_position + Vector3(0, 1.0, 0), CameraRig.CAMERA_BLOCK)
		if not player.get_world_3d().direct_space_state.intersect_ray(sight).is_empty():
			inp.release(&"gun")
			var p := player.global_position
			var door := Vector3(0, p.y, p.z) if lp == null and absf(p.x) > 1.0 else tgt.global_position
			inp.sim_move = world_to_stick(_along(door) if lp != null else door - p)
			return
		inp.sim_move = world_to_stick(to) if d > 10.0 else Vector2.ZERO
		inp.press(&"gun")
		return
	if tgt.warp_left > 0.0 or tgt.state_name == &"knockdown":
		# can't hit it: shoot it or wait at mid range
		inp.sim_move = world_to_stick(to) if d > 4.0 else Vector2.ZERO
		if tgt.state_name == &"knockdown" and d < 15.0:
			inp.press(&"gun")
		else:
			inp.release(&"gun")
		return
	inp.release(&"gun")
	if d > 2.0:
		if d < 6.0 and d > 3.5 and randf() < (0.0 if profile == "novice" else 0.02):
			_do_stinger()
			return
		if _stuck_t > 0.35:
			escape_until = frame + 25
			escape_dir = to.normalized().rotated(Vector3.UP, PI / 2 * (1.0 if randf() < 0.5 else -1.0))
			_stuck_t = 0.0
		if frame < escape_until:
			inp.sim_move = world_to_stick(escape_dir)
			return
		inp.sim_move = world_to_stick(_along(tgt.global_position) if lp != null and d > 4.0 else avoid(to))
		return
	inp.sim_move = Vector2.ZERO
	combo_n += 1
	if tgt is Bailiff and (tgt as Bailiff).guard_up():
		_do_heavy()
		return
	if tgt is Collector:
		if combo_n % 3 == 0:
			_do_heavy()
		else:
			_do_string(tgt)
		return
	# Simple attack mashing, careful varied combos, the all-in borrower, and
	# a heavy/fist specialist exercise different move timing and damage paths.
	if profile == "novice":
		if combo_n % 5 == 0: _do_heavy()
		else: _do_string(tgt)
		return
	if profile == "borrower":
		if combo_n % 3 == 0: _do_heavy()
		else: _do_string(tgt)
		return
	if profile == "brawler":
		if combo_n % 3 == 0: _do_string(tgt)
		else: _do_heavy()
		return
	var pick := combo_n % 5
	if profile == "careful" and combo_n % 3 == 0:
		pick = 2
	if not demo_done["string"]:
		pick = 0
	elif not demo_done["juggle"]:
		pick = 2
	match pick:
		0, 3: _do_string(tgt)
		1: _do_rush()
		2: _do_juggle(tgt)
		4: _do_heavy()

func _do_string(tgt: Clocker) -> void:
	if not demo_done["string"]:
		demo_done["string"] = true
		ev("DEMO_STRING", "lock=%s" % (player.lock_target != null))
	var gaunt := player.weapon == &"gauntlets"
	var taps := 3 if gaunt else 4
	var gap := 19 if gaunt else 12
	for i in taps:
		at(i * gap, func() -> void: inp.tap(&"attack"))
	busy_until = frame + taps * gap + 20

func _do_rush() -> void:
	at(0, func() -> void: inp.tap(&"attack"))
	at(12, func() -> void: inp.tap(&"attack"))
	at(12 + 30, func() -> void: inp.tap(&"attack"))
	busy_until = frame + 75

func _do_heavy() -> void:
	at(0, func() -> void: inp.press(&"attack"))
	at(28, func() -> void: inp.release(&"attack"))
	busy_until = frame + 75

func _do_stinger() -> void:
	if player.lock_target == null:
		return
	var to := player.lock_target.global_position - player.global_position
	inp.sim_move = world_to_stick(to)
	at(0, func() -> void:
		inp.sim_move = world_to_stick(player.lock_target.global_position - player.global_position) if player.lock_target != null else Vector2.ZERO
		inp.tap(&"attack")
		expected_move = &"stinger"
		expected_at = frame + 2)
	at(3, func() -> void: _check_intent())
	busy_until = frame + 45

## Launcher (lock + back + attack held), follow up, J J J in the air with Tick held between swings.
func _do_juggle(tgt: Clocker) -> void:
	if not demo_done["juggle"]:
		demo_done["juggle"] = true
		ev("DEMO_JUGGLE")
	rep["launch_juggles"] += 1
	var away := player.global_position - tgt.global_position
	# a human presses S and J nearly together; the bot presses them on the same frame (best case)
	inp.sim_move = world_to_stick(away)
	inp.press(&"attack")
	expected_move = &"launcher"
	expected_at = frame + 2
	at(2, func() -> void: _check_intent())
	at(3, func() -> void: inp.sim_move = Vector2.ZERO)
	at(26, func() -> void: inp.release(&"attack"))
	for i in 3:
		at(32 + i * 14, func() -> void: inp.tap(&"attack"))
	at(32 + 3 * 14 + 2, func() -> void: inp.press(&"gun"))
	at(32 + 3 * 14 + 60, func() -> void: inp.release(&"gun"))
	busy_until = frame + 32 + 3 * 14 + 62

func _check_intent() -> void:
	if expected_move == &"":
		return
	var got := player.current_move_id if player.state_name == &"attack" else StringName(player.state_name)
	if got != expected_move:
		rep["intent_mismatch"].append([snappedf(tsec, 0.1), String(expected_move), String(got)])
		ev("INTENT_MISMATCH", "%s -> %s" % [expected_move, got])
	expected_move = &""

## BOT_SAVE=file: one real save carried through all missions; spends the Chips on a sensible list before each one.
func _campaign_save() -> void:
	var path := OS.get_environment("BOT_SAVE")
	if FileAccess.file_exists(path):
		Save.model.from_dict(JSON.parse_string(FileAccess.get_file_as_string(path)))
	var got: Array = []
	var buys := ["vitality", "edge", "rewind_step", "vitality", "edge", "reserve", "second_hand", "tickmag", "vitality", "edge", "reserve", "mend", "mend", "tickmag", "round_trip", "weight", "credit"]
	match profile:
		"novice":
			buys = ["vitality", "vitality", "edge", "reserve", "vitality", "edge", "tickmag", "edge", "reserve"]
		"careful":
			buys = ["vitality", "reserve", "edge", "rewind_step", "vitality", "reserve", "tickmag", "edge", "mend", "mend"]
		"borrower":
			buys = ["reserve", "credit", "edge", "vitality", "reserve", "credit", "overtime", "edge", "vitality", "credit", "reserve", "edge", "second_hand"]
		"brawler":
			buys = ["vitality", "edge", "vitality", "reserve", "tickmag", "weight", "weight", "vitality", "weight", "mend", "edge"]
	for id in buys:
		# These upgrades live in Ilse's workshop, only once accessible.
		if id in ["weight", "mend"] and not Campaign.town_open("row"):
			continue
		var target := 1
		if ShopData.ATTRIBUTES.has(id):
			target = got.count(id) + 1
			got.append(id)
			if Save.model.level(id) >= target:
				continue
		elif Save.model.owns(id):
			continue
		if not Save.model.buy(id):
			break
	rep["levels"] = Save.model.levels.duplicate()
	rep["moves"] = Save.model.moves.duplicate()

func finish() -> void:
	# Only successful game-generated receipt/clear signals advance the save.
	if bool(rep["mission_clear"]) and OS.get_environment("BOT_SAVE") != "":
		var sf := FileAccess.open(OS.get_environment("BOT_SAVE"), FileAccess.WRITE)
		if sf == null:
			push_error("Could not write isolated bot save")
			rep["mission_clear"] = false
		else:
			sf.store_string(JSON.stringify(Save.model.to_dict()))
			sf.close()
	rep["mission_id"] = mc.mission_id
	rep["receipt_visible"] = hud.clear_panel.visible
	rep["saved_clear"] = Save.model.cleared(mc.mission_id)
	rep["ending_restored"] = Save.model.ending == "restored"
	rep["ending_extra"] = Save.model.talked("ending_extra")
	rep["ending_films"] = _ending_films.keys()
	rep["weapon_switches"] = _weapon_switches
	rep["borrow_held_s"] = snappedf(_borrow_frames * DT, 0.1)
	rep["timed_out"] = not bool(rep["mission_clear"]) and tsec > max_time_s
	rep["borrowed"] = snappedf(TimeDebt.borrowed, 0.1)
	rep["bank"] = Save.model.chips
	rep["time_s"] = snappedf(tsec, 0.1)
	rep["frames"] = frame
	rep["shots"] = player.shots_fired
	rep["hits_landed"] = player.hits_landed
	rep["final_state"] = String(mc.state)
	rep["arena"] = mc.current_arena
	var f := FileAccess.open(OS.get_environment("BOT_REPORT") if OS.get_environment("BOT_REPORT") != "" else "user://bot_report.json", FileAccess.WRITE)
	if f == null:
		push_error("Could not write bot report")
		get_tree().quit(2)
		return
	f.store_string(JSON.stringify(rep, "  "))
	f.close()
	print("BOT DONE t=", rep["time_s"], " clear=", rep["mission_clear"], " deaths=", rep["deaths"])
	if lp != null:
		lp.free_rids()
		lp = null
	get_tree().quit(0 if bool(rep["mission_clear"]) else 1)
