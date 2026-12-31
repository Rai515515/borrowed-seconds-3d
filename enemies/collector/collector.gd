class_name Collector
extends Clocker
## THE COLLECTOR, Mission 1 boss. Three phases (docs/ENEMIES_BOSS_PROGRESSION.md §2). One state script
## (boss_state.gd) forwards to boss_update(); the state names are circle, windup, strike, recover, stagger, roar, dead.
signal phase_changed(phase: int)
signal summon_requested(types: Array)
signal defeated
const STAGGER_NEED: Array[float] = [100.0, 120.0, 140.0]
const STAGGER_S := 3.0
const STAGGER_DAMAGE_MULT := 1.25
const ROAR_S := 1.5
const ARC_REACH := 3.2
const WEDGES := 12
const WEDGE_STEP := 0.35
const SUMMON_EVERY := 25.0
const OVERDUE_HP := 0.15
var phase: int = 1
var max_phase: int = 3                    # Mission 1 only shows the first two; the clock face is kept for Mission 4
var stagger: float = 0.0
var stagger_mult: float = 1.0            # how hard he is to stun (the Regent: more)
var centre: Vector3 = Vector3(0, 0, -76)   # arena centre for Midnight
var move: MoveData
var attack_name: String = ""
var forced_attack: String = ""            # tests
var gap: float = 1.6
var summon_t: float = 8.0
var summoned_bailiff: bool = false
@export var summon_types: Array = []      # phase 2 helpers: a list of groups; empty = the Collector's own
var wedges: Array[int] = []
var wedge_i: int = 0
var last_blink_behind: float = 0.0        # dot(player facing, player->boss) at the last Blink Cut
var last_safe_hits: int = 0
var attack_log: Array[String] = []
var _moves: Dictionary = {}
var _last_attack: String = ""

func _ready() -> void:
	super()
	for n in ["reap", "hook", "tally", "blink", "midnight"]:
		_moves[n] = load("res://data/enemies/collector_%s.tres" % n)
	Events.perfect_dodge.connect(_on_perfect_dodge)
	change_state(&"circle")

func stagger_ratio() -> float:
	return clampf(stagger / (STAGGER_NEED[phase - 1] * stagger_mult), 0.0, 1.0)

func invulnerable() -> bool:
	return state_name == &"roar" or not pivot.visible

func _physics_process(delta: float) -> void:
	if phase == 2 and state_name != &"roar":
		summon_t -= delta * time_scale_here()
		if summon_t <= 0.0:
			summon_t = SUMMON_EVERY
			if not summon_types.is_empty():
				summon_requested.emit(summon_types[randi() % summon_types.size()])
			elif not summoned_bailiff and randf() < 0.4:
				summoned_bailiff = true
				summon_requested.emit(["bailiff"])
			else:
				summon_requested.emit(["clocker", "clocker"])
	super(delta)

# ---------- being hit ----------
func receive_hit(info: HitInfo) -> bool:
	if not is_alive() or warp_left > 0.0 or invulnerable():
		return false
	var staggered := state_name == &"stagger"
	var dmg := info.damage * (STAGGER_DAMAGE_MULT if staggered else 1.0)
	health.damage(dmg)
	hits_taken += 1
	Events.hit_landed.emit(info.source, self, dmg)
	visual.flash(0.05, Color(1.0, 0.9, 0.75, 0.3))   # a blink, not a solid orange figure (D12)
	HitSpark.spawn(get_tree().current_scene, global_position + Vector3(0, 1.4, 0), Color(1.0, 0.85, 0.4), 2.0 if info.heavy else 1.0)
	HitStop.request(self, info.hitstop_s * 0.6)
	if health.is_dead():
		_die(info)
		defeated.emit()
		return true
	var frac := health.current / health.max_health
	var want_phase := 3 if frac <= 0.33 else (2 if frac <= 0.66 else 1)
	want_phase = mini(want_phase, max_phase)
	if want_phase > phase:
		_enter_phase(want_phase)
		return true
	if staggered:
		if info.launch_height > 0.0:
			velocity.y = sqrt(2.0 * CombatConsts.GRAVITY * info.launch_height)
		if not is_on_floor():
			juggle_left = CombatConsts.JUGGLE_TIME_S
			velocity.y = maxf(velocity.y, -1.0)
		return true
	add_stagger(dmg * (2.0 if info.heavy else (0.5 if info.move_id == &"tick" else 1.0)))
	return true

func add_stagger(v: float) -> void:
	if state_name in [&"stagger", &"roar", &"dead"]:
		return
	stagger += v
	if stagger >= (STAGGER_NEED[phase - 1] * stagger_mult):
		stagger = 0.0
		_reset_attack()
		PopText.spawn(get_tree().current_scene, global_position + Vector3(0, 3.0, 0), "STAGGERED", Color(1.0, 0.85, 0.3))
		Sfx.play(get_tree().current_scene, "break", global_position)
		change_state(&"stagger")

func _on_perfect_dodge() -> void:
	if is_alive():
		add_stagger((STAGGER_NEED[phase - 1] * stagger_mult) * 0.08)

func _enter_phase(p: int) -> void:
	phase = p
	stagger = 0.0
	summon_t = 6.0
	_reset_attack()
	change_state(&"roar")
	phase_changed.emit(p)

func _reset_attack() -> void:
	pivot.visible = true
	hitbox.set_active(false)
	get_tree().call_group("floor_marks", "queue_free")
	velocity = Vector3.ZERO

func debug_kill() -> void:
	pivot.visible = true
	if state_name == &"roar":
		change_state(&"circle")
	phase = 3
	super()

## A hit of his landed: steal a Second (and below 15 % add Debt on top).
func on_player_hit() -> void:
	TimeDebt.steal(1.0)
	var p := get_player()
	if p != null:
		PopText.spawn(get_tree().current_scene, p.global_position + Vector3(0, 2.2, 0), "-1s", Color(1.0, 0.2, 0.8))
	if health.current / health.max_health <= OVERDUE_HP:
		TimeDebt.debt += 1.0

# ---------- states ----------
func boss_enter(s: StringName) -> void:
	var root := get_tree().current_scene
	match s:
		&"circle":
			visual.set_telegraph(0.0)
			visual.set_glow(Color(0, 0, 0, 0))
			gap = randf_range(0.6, 0.9) if phase == 3 else randf_range(0.8, 1.4)
		&"windup":
			attacks_started += 1
			_begin_windup(root)
		&"strike":
			_begin_strike(root)
		&"recover":
			visual.set_telegraph(0.0)
			visual.set_glow(Color(0, 0, 0, 0))
		&"stagger":
			visual.set_telegraph(0.0)
			visual.set_glow(Color(1.0, 0.85, 0.3, 0.25))
			visual.play_fit(&"U2_Idle_Shield_Break", 1.0)
		&"roar":
			visual.set_telegraph(1.0)
			visual.hold_pose(&"U2_OverhandThrow", 0.2)
			Sfx.play(root, "roar")
			Events.camera_shake_requested.emit(0.15, 0.6)

func boss_update(s: StringName, t: float, d: float) -> void:
	var p := get_player()
	if p == null:
		return
	var to := flat_to_player()
	match s:
		&"circle":
			if p.state_name == &"dead":
				friction(30.0)
				visual.play(&"Idle")
				return
			face(to, 8.0)
			var want := Vector3.ZERO
			if to.length() > 2.8:
				want = steer(p.global_position) * data.jog_speed * (1.25 if phase == 3 else 1.0)
				visual.play(&"Jog_Fwd")
			else:
				visual.play(&"Idle")
			var h := Vector3(velocity.x, 0, velocity.z).move_toward(want, 25.0 * d)
			velocity.x = h.x
			velocity.z = h.z
			if t >= gap and attack_cooldown <= 0.0:
				_choose_attack(to.length())
		&"windup":
			friction(30.0)
			var k := clampf(t / move.startup_s, 0.0, 1.0)
			visual.set_telegraph(k)
			visual.set_glow(Color(1.0, 0.2, 0.8, 0.3 * k))
			if attack_name in ["reap", "hook", "tally"] and t < move.startup_s - 0.2:
				face(to, 10.0)
			if attack_name == "blink" and not pivot.visible and t >= 0.0:
				pivot.visible = true
			if t >= move.startup_s:
				change_state(&"strike")
		&"strike":
			if attack_name == "hook" and t < move.active_s:
				var f := facing()
				velocity.x = f.x * move.lunge_speed
				velocity.z = f.z * move.lunge_speed
			else:
				friction(40.0)
			if attack_name == "midnight":
				_update_midnight(t)
			elif t >= move.active_s:
				change_state(&"recover")
		&"recover":
			friction(35.0)
			if t >= move.recovery_s * (0.7 if phase == 3 else 1.0):
				change_state(&"circle")
		&"stagger":
			friction(8.0)
			if t >= STAGGER_S and is_on_floor():
				change_state(&"circle")
		&"roar":
			friction(30.0)
			if t >= ROAR_S:
				change_state(&"circle")

func _choose_attack(dist: float) -> void:
	var pool: Array[String] = []
	if dist <= 3.4:
		pool = ["reap", "reap", "hook"]
	else:
		pool = ["hook", "tally", "tally"]
	if phase >= 2:
		pool.append_array(["blink", "blink"])
	if phase >= 3:
		pool.append_array(["midnight", "midnight"])
	var pick: String = pool[randi() % pool.size()]
	if pick == _last_attack:
		pick = pool[randi() % pool.size()]
	if forced_attack != "":
		pick = forced_attack
	start_attack_named(pick)

func start_attack_named(n: String) -> void:
	attack_name = n
	_last_attack = n
	attack_log.append(n)
	move = _moves[n]
	change_state(&"windup")

func _begin_windup(root: Node) -> void:
	var p := get_player()
	Sfx.play(root, "tele_heavy", global_position)
	var c := data.telegraph_color
	match attack_name:
		"reap":
			visual.play(&"U2_Sword_Regular_B", clampf(0.27 / move.startup_s, 0.3, 2.0), 0.1)
			var a := pivot.rotation.y
			FloorMark.sector(root, global_position, 0.0, ARC_REACH, a - 1.7, 3.4, c, move.startup_s)
		"hook":
			visual.play(&"U2_Sword_Dash_RM", clampf(0.33 / move.startup_s, 0.3, 2.0), 0.1)
			FloorMark.line(root, global_position, facing(), move.lunge_speed * move.active_s + 1.5, 1.4, c, move.startup_s)
		"tally":
			visual.play(&"Spell_Simple_Shoot", clampf(0.25 / move.startup_s, 0.3, 2.0), 0.1)
			for a in [0.0, 0.28, -0.28]:
				FloorMark.line(root, global_position, facing().rotated(Vector3.UP, a), 14.0, 0.5, c, move.startup_s)
		"blink":
			Sfx.play(root, "blink")
			_smoke()
			var back := -p.facing
			var spot := p.global_position + back * 1.8
			var q := PhysicsRayQueryParameters3D.create(p.global_position + Vector3(0, 1, 0), spot + Vector3(0, 1, 0), CombatConsts.L_WORLD)
			if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				spot = p.global_position - back * 1.8
				q = PhysicsRayQueryParameters3D.create(p.global_position + Vector3(0, 1, 0), spot + Vector3(0, 1, 0), CombatConsts.L_WORLD)
				if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():   # cornered: come from the open side
					spot = p.global_position + (centre - p.global_position).normalized() * 1.8
			global_position = Vector3(spot.x, p.global_position.y if p.is_on_floor() else global_position.y, spot.z)
			var d := p.global_position - global_position
			last_blink_behind = p.facing.dot(-Vector3(d.x, 0, d.z).normalized())
			pivot.rotation.y = atan2(-d.x, -d.z)
			pivot.visible = false   # reappears when the tell starts glowing
			_smoke()
			FloorMark.circle(root, global_position, 2.5, c, move.startup_s)
			visual.play(&"U2_Sword_Regular_C", clampf(0.66 / move.startup_s, 0.3, 2.0), 0.0)
		"midnight":
			_smoke()
			global_position = centre + Vector3(0, 0.1, 0)
			_smoke()
			visual.hold_pose(&"U2_OverhandThrow", 0.25)
			var all: Array[int] = []
			for i in WEDGES:
				all.append(i)
			all.shuffle()
			wedges = all.slice(0, 4)
			wedge_i = 0
			# show the whole clock face; the four that will blast are lit
			for i in WEDGES:
				var lit := wedges.has(i)
				FloorMark.sector(root, global_position, 2.0, 14.0, i * TAU / WEDGES + 0.02, TAU / WEDGES - 0.04,
					c if lit else Color(0.2, 0.25, 0.5), move.startup_s + (wedges.find(i) + 1) * WEDGE_STEP if lit else move.startup_s)

func _begin_strike(root: Node) -> void:
	var p := get_player()
	visual.set_telegraph(0.6)
	if attack_name != "midnight":
		Sfx.play(root, "shot" if attack_name == "tally" else ("slam" if attack_name == "blink" else "swing_heavy"), global_position)
	match attack_name:
		"reap":
			var d := flat_to_player()
			if d.length() <= ARC_REACH + 0.3 and facing().dot(d.normalized()) > -0.15 and p.global_position.y - global_position.y < 1.4:
				if p.receive_hit(make_info(move, d)):
					on_player_hit()
			HitSpark.spawn(root, global_position + facing() * 2.0 + Vector3(0, 1.0, 0), data.telegraph_color, 2.0)
		"hook":
			hitbox.begin_swing(make_info(move))
			hitbox.set_active(true)
		"tally":
			var from := global_position + Vector3(0, 1.1, 0) + facing() * 0.8
			for a in [0.0, 0.28, -0.28]:
				var o := Orb.spawn(root, from, facing().rotated(Vector3.UP, a), move, self)
				o.speed = 14.0
				o.set_model("clock_hand")
				o.homing = 0.0
		"blink":
			if area_hit(move, global_position, 2.5):
				on_player_hit()
			HitSpark.spawn(root, global_position + Vector3(0, 1.0, 0), data.telegraph_color, 2.0)
		"midnight":
			wedge_i = 0

## Which of the 12 floor slices `pos` is in (0 = from -Z, turning like a yaw angle).
func wedge_of(pos: Vector3) -> int:
	var d := pos - global_position
	return int(fposmod(atan2(-d.x, -d.z), TAU) / (TAU / WEDGES)) % WEDGES

func _update_midnight(t: float) -> void:
	while wedge_i < wedges.size() and t >= wedge_i * WEDGE_STEP:
		var i := wedges[wedge_i]
		wedge_i += 1
		var mid := (i + 0.5) * TAU / WEDGES
		var dir := Vector3(-sin(mid), 0, -cos(mid))
		for r in [4.0, 7.0, 10.0]:
			HitSpark.spawn(get_tree().current_scene, global_position + dir * r + Vector3(0, 0.3, 0), data.telegraph_color, 1.5)
		Sfx.play(get_tree().current_scene, "slam", global_position + dir * 6.0)
		Events.camera_shake_requested.emit(0.1, 0.12)
		var p := get_player()
		var flat := p.global_position - global_position
		if wedge_of(p.global_position) == i and Vector2(flat.x, flat.z).length() <= 14.0:
			last_safe_hits += 1
			if p.receive_hit(make_info(move, Vector3(flat.x, 0, flat.z))):
				on_player_hit()
	if t >= wedges.size() * WEDGE_STEP + 0.2:
		change_state(&"recover")

func _smoke() -> void:
	for i in 3:
		HitSpark.spawn(get_tree().current_scene, global_position + Vector3(0, 0.5 + i * 0.7, 0), Color(1.0, 0.15, 0.8), 1.6)
