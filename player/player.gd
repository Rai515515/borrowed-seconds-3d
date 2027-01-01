class_name Player
extends CharacterBody3D
## Third-person fighter. Gameplay drives movement (no root motion). States are child nodes of $States.
signal state_changed(state_name: StringName)
signal respawned

const RUN_SPEED := 7.0
const SPRINT_SPEED := 9.5
const SPRINT_AFTER_S := 1.2
const STRAFE_SPEED := 5.5      # locked on: side-step while facing the target
const LOCK_HOLD_RELEASE_S := 0.4
const ACCEL := 60.0
const AIR_ACCEL := 22.0
const JUMP_VELOCITY := 9.5
const JUMP_CUT := 2.4            # extra gravity while rising after Jump is let go: tap = hop, hold = full jump
const FALL_GRAVITY := 1.2        # a little heavier on the way down
const COYOTE_S := 0.1            # Jump still counts as a ground jump this long after running off an edge
const AIM_SETTINGS := preload("res://data/touch/touch_settings.gd")
const GLIDE_FROM := 1.7          # a ground hit slides you onto a target up to GLIDE_TO away
const GLIDE_TO := 4.0
const GLIDE_SPEED := 12.0
const CHAIN_DODGE_S := 0.4       # dodges closer together than this are a chain; from the third on they protect less
const MOVE_IDS: Array[StringName] = [&"ground_1", &"ground_2", &"ground_3", &"ground_4", &"rush_3", &"heavy",
	&"launcher", &"stinger", &"air_1", &"air_2", &"air_3", &"helm_breaker",
	&"second_hand", &"round_trip", &"overtime", &"clock_break", &"gaunt_shock", &"gaunt_1", &"gaunt_2", &"gaunt_3", &"gaunt_heavy"]
## Tick energy stream: lower damage than a committed blade combo; no forced firing pauses.
const TICK_DAMAGE := 4.0
const TICK_INTERVAL := 0.12
const TICK_RANGE := 30.0
const TICK_STYLE := 3
const SPECIALS: Array[StringName] = [&"launcher", &"stinger", &"helm_breaker", &"heavy", &"gaunt_heavy"]
const TICK_RELOAD_S := 0.12 # old magazine timing retained for read-only callers; pulse cadence stays continuous.
const BREAK_COST := 1.5
const BREAK_HOLD_S := 0.38
const BREAK_MOVES: Array[StringName] = [&"clock_break", &"gaunt_shock"]
const HEAL_HOLD_S := 1.0
const HEAL_COST := 3.0
const HEAL_HP := 25.0
const OVERCLOCK_DAMAGE := 1.3
const OVERCLOCK_STYLE := 1.5
const SECOND_HAND_HOLD_S := 0.6
const SECOND_HAND_COST := 1.0
const COLLECT_HOLD_S := 0.5
const OVERTIME_COST := 4.0

@onready var pivot: Node3D = $Pivot
@onready var visual: PlayerVisual = $Pivot/Visual
@onready var hitbox: HitboxComponent = $Pivot/Hitbox
@onready var hurtbox: HurtboxComponent = $Hurtbox
@onready var health: HealthComponent = $Health
@onready var input: PlayerInput = $Input

var moves: Dictionary = {}
var states: Dictionary = {}
var state: PlayerState
var state_name: StringName = &""
var clock: float = 0.0
var left_ground_at: float = -9.0
var carry_sprint: bool = false   # dodge or landing at speed goes straight into the sprint
var air_speed: float = RUN_SPEED
var dodge_chain: int = 0
var dodge_end: float = -9.0
var _prev_pos: Vector3
var _cur_pos: Vector3
var frozen: bool = false
var buffer: InputBuffer = InputBuffer.new()
var facing: Vector3 = Vector3(0, 0, -1)
var lock_target: Node3D
var air_jumps_left: int = 1
var attack_held_t: float = -1.0
# Snapshot the attack gesture at the press, not when a future cancel opens.
# A target moving past the player or a changing camera/stick direction must not
# reinterpret buffered Stinger as Launcher (or vice versa).
var _attack_press_dot: float = 0.0
var _attack_press_modifier: bool = false
var last_move: MoveData
var last_move_t: float = 0.0
var last_move_end_clock: float = 0.0
var spawn_transform: Transform3D
# --- S10: the phone's LAUNCH / SLAM button. The intent is fixed at the press, so a camera turn cannot change it. ---
const SPECIAL_RANGE := 4.0
var special_held: bool = false      # holding it follows the enemy up, like holding Attack
var followed_once: bool = false     # stops the "hold to follow" hint
var _intent: StringName = &""       # &"launch" / &"slam" while that press waits in the buffer
var juggle_target: Node3D           # the enemy he launched stays the target until it lands
var _juggle_at: float = -9.0
var hits_landed: int = 0
var current_move_id: StringName = &""
var fire_cd: float = 0.0
var _beam: MeshInstance3D
var _beam_requested: bool = false
var _beam_audio_cd: float = 0.0
var _aim_target: Node3D
var _swing_target: Node3D
var _break_used: bool = false
var shots_fired: int = 0
var _charge_k: float = 0.0
var _lock_held: float = -1.0
var _stick_flicked: bool = false
# --- attributes (set from the save by apply_loadout) ---
var damage_mult: float = 1.0
var fist_mult: float = 1.0
var heal_hp: float = HEAL_HP
var tick_damage: float = TICK_DAMAGE
var tick_mag: int = 6
var shots_left: int = 6
var attack_speed: float = 1.0       # "Rush Hour" pickup
var heal_t: float = -1.0
var air_dodged: bool = false
var overtime_used: bool = false
var _second_used: bool = false
var _heavy_used: bool = false
var _gun_held_t: float = 0.0
var _tethered: bool = false
var weapon_locked: bool = false      # a side job said: fists only
var weapon: StringName = &"blade"   # or &"gauntlets" (from Mission 3)
var hub_mode: bool = false     # Night Market hub: no lock-on, Overclock, Tick or heal

func _ready() -> void:
	buffer.attack_window = 0.32 # intentional attack taps survive the hit-stop before recovery
	visual.boost_readability()
	visual.walks_like("ground")
	(load("res://ui/touch/touch_controls.gd") as GDScript).attach(self, self)
	for id in MOVE_IDS:
		moves[id] = load("res://data/moves/%s.tres" % id)
	for s in $States.get_children():
		var ps := s as PlayerState
		ps.player = self
		states[StringName(String(s.name).to_lower())] = ps
	add_to_group("player")
	for c in get_children():
		if c is BlobShadow:
			c.crowd_ring = true
	hitbox.hit.connect(_on_hitbox_hit)
	health.died.connect(_on_died)
	spawn_transform = global_transform
	Events.guard_broken.connect(func(_e: Node) -> void: StyleMeter.add_bonus(StyleMeter.GUARD_BREAK_BONUS))
	apply_loadout()
	change_state(&"idle")

## Attributes bought in the shop.
func apply_loadout() -> void:
	var s: SaveModel = Save.model
	health.max_health = s.value("vitality") + (25.0 if Loot.run_items.has("broth") else 0.0)
	health.heal_full()
	damage_mult = s.value("edge") * (1.12 if Loot.run_items.has("skewer") else 1.0)
	fist_mult = s.value("weight")
	heal_hp = HEAL_HP * s.value("mend")
	wear_coat()
	tick_mag = int(s.value("tickmag"))
	shots_left = tick_mag
	tick_damage = TICK_DAMAGE * (1.0 + 0.1 * s.level("tickmag"))

## Colour from the tailor (looks only).
func wear_coat() -> void:
	var c: String = Save.model.coat
	visual.coat_colour(ShopData.COATS[c]["tint"] if ShopData.COATS.has(c) else Color.WHITE)

func owns(move_id: String) -> bool:
	return Save.model.owns(move_id)

func heal(amount: float) -> void:
	health.current = minf(health.current + amount, health.max_health)
	health.changed.emit(health.current, health.max_health)

# ---------- time debt ----------
func _poll_time(delta: float) -> void:
	var held_borrow := input.held(&"borrow")
	var want := held_borrow and state_name != &"dead" and not hub_mode
	# A credit cap can interrupt Overclock and later resume it while the same
	# button remains held. Only releasing Borrow rearms once-per-hold specials.
	if not held_borrow:
		overtime_used = false
		_break_used = false
	var was := TimeDebt.overclock
	TimeDebt.set_overclock(want)
	if TimeDebt.overclock and not was:
		Sfx.play(get_tree().current_scene, "blink")
	# heal: hold F for 1 s, a hit interrupts it
	if not hub_mode and input.just_pressed(&"heal") and health.current < health.max_health and TimeDebt.can_spend(HEAL_COST):
		heal_t = 0.0
	if heal_t >= 0.0:
		if not input.held(&"heal") or state_name == &"hitstun" or state_name == &"dead":
			heal_t = -1.0
		else:
			heal_t += delta
			visual.set_glow(Color(0.2, 1.0, 0.4, 0.35 * heal_t))
			if heal_t >= HEAL_HOLD_S:
				heal_t = -1.0
				# Borrow (or another time action) can consume credit during the
				# one-second charge. Recheck the complete cost before healing.
				if TimeDebt.can_spend(HEAL_COST):
					TimeDebt.spend(HEAL_COST)
					var previous_hp := health.current
					heal(heal_hp)
					var healed := health.current - previous_hp
					PopText.spawn(get_tree().current_scene, global_position + Vector3(0, 2.2, 0), "+%d" % roundi(healed), Color(0.3, 1.0, 0.45))
					Sfx.play(get_tree().current_scene, "heal")
				else:
					PopText.spawn(get_tree().current_scene, global_position + Vector3(0, 2.2, 0), "NEED 3 SECONDS", Color(1.0, 0.65, 0.3))
		if heal_t < 0.0:
			visual.set_glow(Color(0, 0, 0, 0))

# ---------- bought moves ----------
func _poll_moves(delta: float) -> void:
	if hub_mode:
		return
	if input.just_pressed(&"weapon_switch") and not weapon_locked and state_name != &"attack":
		set_weapon(&"blade" if weapon == &"gauntlets" else &"gauntlets")
	# Heavy: keep holding J and the first swing turns into the guard breaker
	if not input.held(&"attack"):
		_heavy_used = false
	elif not _heavy_used and is_on_floor() and _can_turn_heavy():
		# Holding attack during borrowed time is a deliberate, once-per-hold special.
		# A short tap keeps the normal combo and never spends extra Seconds.
		if TimeDebt.overclock and attack_held_t >= BREAK_HOLD_S and not _break_used and TimeDebt.can_spend(BREAK_COST):
			_heavy_used = true
			start_attack(moves[&"gaunt_shock" if weapon == &"gauntlets" else &"clock_break"])
		elif attack_held_t >= CombatConsts.HEAVY_HOLD_S and (not TimeDebt.overclock or _break_used or not TimeDebt.can_spend(BREAK_COST)):
			_heavy_used = true
			start_attack(moves[&"gaunt_heavy" if weapon == &"gauntlets" else &"heavy"])
	# Second Hand: keep holding J after a ground string
	if not input.held(&"attack"):
		_second_used = false
	elif owns("second_hand") and not _second_used and attack_held_t >= SECOND_HAND_HOLD_S and is_on_floor() \
			and state_name in [&"attack", &"idle", &"run"] and String(current_move_id).begins_with("ground_") \
			and clock - last_move_end_clock < 0.5 and TimeDebt.can_spend(SECOND_HAND_COST):
		_second_used = true
		TimeDebt.spend(SECOND_HAND_COST)
		start_attack(moves[&"second_hand"])
	# Collect Call: keep holding K on a locked target
	if not input.held(&"gun"):
		_gun_held_t = 0.0
		_tethered = false
		return
	_gun_held_t += delta
	if owns("collect_call") and not _tethered and _gun_held_t >= COLLECT_HOLD_S and lock_target != null and _target_ok(lock_target):
		_tethered = true
		collect_call(lock_target as Clocker)

## Swap between the Chrono Blade and the Debt Gauntlets (slow, heavy, break guards on the third hit).
func set_weapon(w: StringName) -> void:
	if w == weapon or (w == &"gauntlets" and not owns("gauntlets")):
		return
	weapon = w
	last_move = null
	visual.show_fists(w == &"gauntlets")
	Sfx.play(get_tree().current_scene, "reload")
	if is_inside_tree():
		PopText.spawn(get_tree().current_scene, global_position + Vector3(0, 2.3, 0), "GAUNTLETS" if w == &"gauntlets" else "CHRONO BLADE", Color(1.0, 0.75, 0.3) if w == &"gauntlets" else Color(0.3, 1.0, 1.0))

func _can_turn_heavy() -> bool:
	if state_name == &"attack":
		return current_move_id in [&"ground_1", &"gaunt_1"]
	return state_name in [&"idle", &"run"] and current_move_id in [&"ground_1", &"gaunt_1"] and clock - last_move_end_clock < 0.25

## Light enemies come to you; you go to the heavy ones.
func collect_call(e: Clocker) -> void:
	if e == null or e is Courier:
		return
	var to := e.global_position - global_position
	to.y = 0
	if to.length() < 2.2:
		return
	var heavy_one := e is Bailiff or e is Collector
	TickFx.shot(get_tree().current_scene, global_position + Vector3(0, 1.2, 0), e.global_position + Vector3(0, 1.0, 0))
	var mover: Node3D = self if heavy_one else e
	var goal := e.global_position - to.normalized() * 1.8 if heavy_one else global_position + to.normalized() * 1.6
	goal.y = mover.global_position.y
	var q := PhysicsRayQueryParameters3D.create(mover.global_position + Vector3(0, 0.8, 0), goal + Vector3(0, 0.8, 0), CombatConsts.L_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		goal = (hit["position"] as Vector3) - to.normalized() * (0.5 if heavy_one else -0.5) - Vector3(0, 0.8, 0)
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(mover, "global_position", goal, 0.22)

## One Overtime flurry hit on the locked target (no hit box needed).
func overtime_hit() -> void:
	var t := lock_target as Clocker
	if t == null or not _target_ok(t) or global_position.distance_to(t.global_position) > 4.5:
		return
	Sfx.play(get_tree().current_scene, "swing")
	var i := make_info(moves[&"overtime"])
	if t.receive_hit(i):
		_on_hitbox_hit(t, i)

## Everyone within `radius` (spin slash).
func area_attack(m: MoveData) -> void:
	for n in get_tree().get_nodes_in_group("targetable"):
		var t := n as Node3D
		if t == null or not _target_ok(t) or t.global_position.distance_to(global_position) > m.radius + 0.4 or not _visible_target(t):
			continue
		var i := make_info(m)
		var away := t.global_position - global_position
		away.y = 0
		i.knockback = away.normalized() * absf(m.knockback.z)
		if t.has_method("receive_hit") and t.receive_hit(i):
			_on_hitbox_hit(t, i)

# ---------- state machine ----------
func change_state(new_name: StringName, args: Dictionary = {}) -> void:
	if state != null:
		state.exit()
	state_name = new_name
	state = states[new_name]
	state.enter(args)
	state_changed.emit(new_name)

## Where he is drawn this frame: between the last two physics steps, so he glides on 90 and 120 Hz screens too.
func smooth_position() -> Vector3:
	if _prev_pos.distance_squared_to(_cur_pos) > 1.0 or _cur_pos.distance_squared_to(global_position) > 0.0001:
		return global_position   # teleported: no sliding across the map
	return _prev_pos.lerp(_cur_pos, Engine.get_physics_interpolation_fraction())

func _process(_delta: float) -> void:
	pivot.position = smooth_position() - global_position

func _physics_process(delta: float) -> void:
	_beam_requested = false
	clock += delta
	pivot.position = Vector3.ZERO   # hit boxes always sit on the real position
	_prev_pos = global_position
	_cur_pos = global_position
	_poll_input(delta)
	fire_cd = maxf(fire_cd - delta, 0.0)
	_beam_audio_cd = maxf(_beam_audio_cd - delta, 0.0)
	_poll_time(delta)
	if is_on_floor():
		air_dodged = false
	if frozen:
		if not input.held(&"gun"):
			_hide_tick_beam()
		return # hit-stop: hold velocity, timers and animation
	if not is_instance_valid(lock_target) and typeof(lock_target) == TYPE_OBJECT:
		lock_target = null
		set_lock(null)
	elif lock_target != null and not _target_ok(lock_target):
		set_lock(null)
	_age_juggle_target()
	_poll_moves(delta)
	state.physics_update(delta)
	if not _beam_requested:
		_hide_tick_beam()
	StepUp.assist(self, delta)
	move_and_slide()
	_cur_pos = global_position

func _poll_input(delta: float) -> void:
	for a in [&"attack", &"jump", &"dodge"]:
		if a == &"attack" and hub_mode:   # attack buttons do nothing in the hub (H14)
			continue
		if input.just_pressed(a):
			buffer.push(a, clock)
	if input.just_pressed(&"attack"):
		_intent = &""   # a plain Attack press replaces a waiting LAUNCH / SLAM
		attack_held_t = 0.0
	elif input.held(&"attack") and attack_held_t >= 0.0:
		attack_held_t += delta
	else:
		attack_held_t = -1.0
	# Q: lock on; again = next target to the right (none left = let go); hold Q = let go (not in the hub)
	if hub_mode:
		_lock_held = -1.0
	elif input.just_pressed(&"lock_on"):
		var had := lock_target != null
		if had:
			switch_lock(1)
		else:
			toggle_lock()
		_lock_held = 0.0 if had else -1.0
	elif _lock_held >= 0.0 and input.held(&"lock_on"):
		_lock_held += delta
		if _lock_held >= LOCK_HOLD_RELEASE_S:
			set_lock(null)
			_lock_held = -1.0
	else:
		_lock_held = -1.0
	_poll_flick()
	if input.just_pressed(&"attack") and not hub_mode:
		# Lock and Attack can arrive together; sample after the lock action.
		_attack_press_modifier = modifier_active()
		_attack_press_dot = move_dot_facing() if _attack_press_modifier else 0.0
	# the chest clock glows while Attack is held toward the Heavy
	var k := clampf((attack_held_t - 0.1) / 0.25, 0.0, 1.0) if attack_held_t >= 0.0 else 0.0
	if k != _charge_k:
		_charge_k = k
		visual.set_telegraph(k, 3.0)

func set_frozen(on: bool) -> void:
	frozen = on
	visual.set_frozen(on)

# ---------- movement helpers ----------
func camera_yaw() -> float:
	var rig := get_tree().get_first_node_in_group("camera_rig") as Node3D
	return rig.rotation.y if rig != null else 0.0

## Camera-relative stick direction (length 0..1), ZERO inside the dead zone.
func world_move() -> Vector3:
	var v := input.move()
	if v.length() < 0.15:
		return Vector3.ZERO
	return Vector3(v.x, 0, v.y).rotated(Vector3.UP, camera_yaw()).limit_length(1.0)

func apply_gravity(delta: float, scale: float = 1.0) -> void:
	if not is_on_floor():
		velocity.y -= CombatConsts.GRAVITY * scale * delta
	elif velocity.y <= 0.0:
		velocity.y = -0.5

## Air movement shared by jump and fall: keeps the speed you took off with; short press = short hop.
func air_move(delta: float) -> void:
	var g := 1.0
	if velocity.y > 0.0 and state_name == &"jump" and not input.held(&"jump"):
		g = JUMP_CUT
	elif velocity.y < 0.0:
		g = FALL_GRAVITY
	apply_gravity(delta, g)
	var wm := world_move()
	ground_accel(delta, wm * air_speed, AIR_ACCEL)
	if wm != Vector3.ZERO:
		turn_toward(wm, delta, 12.0)

## Speed along the ground when he leaves it (a jump from a sprint stays a sprint jump).
func note_takeoff() -> void:
	air_speed = clampf(Vector2(velocity.x, velocity.z).length(), RUN_SPEED, SPRINT_SPEED)

func can_ground_jump() -> bool:
	return is_on_floor() or (state_name == &"fall" and clock - left_ground_at <= COYOTE_S)

## Falling and about to land: hold a pressed Jump for the ground instead of burning the second jump.
func about_to_land() -> bool:
	if velocity.y >= 0.0:
		return false
	var from := global_position + Vector3(0, 0.1, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (0.1 - velocity.y * 0.1), CombatConsts.L_WORLD)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func ground_accel(delta: float, target: Vector3, accel: float = ACCEL) -> void:
	var h := Vector3(velocity.x, 0, velocity.z).move_toward(target, accel * delta)
	velocity.x = h.x
	velocity.z = h.z

func snap_face(dir: Vector3) -> void:
	var d := Vector3(dir.x, 0, dir.z)
	if d.length() < 0.001:
		return
	facing = d.normalized()
	pivot.rotation.y = atan2(-facing.x, -facing.z)

func turn_toward(dir: Vector3, delta: float, rate: float = 20.0) -> void:
	var d := Vector3(dir.x, 0, dir.z)
	if d.length() < 0.001:
		return
	var want := atan2(-d.x, -d.z)
	pivot.rotation.y = lerp_angle(pivot.rotation.y, want, 1.0 - exp(-rate * delta))
	facing = Vector3(-sin(pivot.rotation.y), 0, -cos(pivot.rotation.y))

func idle_or_run() -> void:
	if not is_on_floor():
		change_state(&"fall")
	elif world_move() != Vector3.ZERO:
		change_state(&"run")
	else:
		change_state(&"idle")

# ---------- targeting ----------
func _target_ok(t: Node3D) -> bool:
	return is_instance_valid(t) and (not t.has_method("is_alive") or t.is_alive())

func toggle_lock() -> void:
	if lock_target != null:
		set_lock(null)
		return
	var cam_fwd := Vector3(0, 0, -1).rotated(Vector3.UP, camera_yaw())
	var best: Node3D
	var best_score := INF
	for n in get_tree().get_nodes_in_group("targetable"):
		var t := n as Node3D
		if t == null or not _target_ok(t):
			continue
		var to := t.global_position - global_position
		var dist := Vector3(to.x, 0, to.z).length()
		if dist > 18.0:
			continue
		var score := dist + Vector3(to.x, 0, to.z).normalized().angle_to(cam_fwd) * 4.0
		if score < best_score:
			best_score = score
			best = t
	set_lock(best)

func set_lock(t: Node3D) -> void:
	if t != null and t != lock_target:
		Sfx.play(get_tree().current_scene, "lock")
	lock_target = t
	var rig := get_tree().get_first_node_in_group("camera_rig") as CameraRig
	if rig != null:
		rig.lock_target = t

## Pad: flick the right stick while locked to change target.
func _poll_flick() -> void:
	var x := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	if absf(x) < 0.3:
		_stick_flicked = false
	elif absf(x) > 0.75 and not _stick_flicked and lock_target != null:
		_stick_flicked = true
		switch_lock(1 if x > 0.0 else -1, false)

## Next target clockwise (dir 1 = to the right) from the current one, as seen from the player.
func switch_lock(dir: int, release_if_alone: bool = true) -> void:
	if lock_target == null:
		return
	var cur := lock_target.global_position - global_position
	var cur_a := atan2(cur.x, cur.z)
	var best: Node3D
	var best_a := TAU + 1.0
	for n in get_tree().get_nodes_in_group("targetable"):
		var t := n as Node3D
		if t == null or t == lock_target or not _target_ok(t):
			continue
		var to := t.global_position - global_position
		if Vector2(to.x, to.z).length() > 18.0:
			continue
		var a := fposmod((cur_a - atan2(to.x, to.z)) * float(dir), TAU)
		if a < best_a:
			best_a = a
			best = t
	if best != null:
		set_lock(best)
	elif release_if_alone:
		set_lock(null)

func to_lock() -> Vector3:
	if lock_target == null or not _target_ok(lock_target):
		return Vector3.ZERO
	var d := lock_target.global_position - global_position
	d.y = 0
	return d

## An assist is body/weapon focus only: it never takes camera ownership.
## Explicit lock-on is still available in manual mode.
func aim_assist_enabled() -> bool:
	# The touch settings dictionary is also used by desktop settings and old saves.
	return bool(AIM_SETTINGS.to_dict().get("aim_assist", Save.model.touch.get("aim_assist", true)))

func _target_point(t: Node3D) -> Vector3:
	return t.global_position + Vector3.UP * 0.95

func _visible_target(t: Node3D) -> bool:
	var origin := global_position + Vector3.UP * 1.05
	var q := PhysicsRayQueryParameters3D.create(origin, _target_point(t), CombatConsts.L_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return true
	# Destructible mission objects own a world-layer solid as well as their hurtbox.
	var blocker := hit.get("collider") as Node
	return blocker != null and t.is_ancestor_of(blocker)

func can_hit_with_melee(target: Node3D) -> bool:
	return is_instance_valid(target) and _visible_target(target)

## Nearest accessible living target, with a preference for where the player intends to move.
## We score rather than rejecting behind/side enemies, so players fighting a crowd don't whiff
## when a foe circles them. Height and walls are real constraints.
func _assist_target(radius: float, heading: Vector3, melee: bool) -> Node3D:
	var best: Node3D
	var best_score := INF
	for n in get_tree().get_nodes_in_group("targetable"):
		var t := n as Node3D
		if t == null or t == self or not _target_ok(t):
			continue
		var to := t.global_position - global_position
		if melee and absf(to.y) > (1.55 if is_on_floor() else 3.0):
			continue
		var flat := Vector3(to.x, 0, to.z)
		var dist := flat.length() if melee else to.length()
		if dist > radius or not _visible_target(t):
			continue
		var angle := flat.normalized().angle_to(heading.normalized()) if flat.length() > 0.01 else 0.0
		var score := dist + angle * (1.15 if melee else 2.4)
		if score < best_score:
			best_score = score
			best = t
	return best

func soft_target() -> Node3D:
	if not aim_assist_enabled():
		return null
	var heading := world_move()
	if heading == Vector3.ZERO:
		heading = facing
	return _assist_target(5.0, heading, true)

func attack_target() -> Node3D:
	if is_instance_valid(lock_target) and _target_ok(lock_target):
		return lock_target
	if not aim_assist_enabled():
		return null
	if _keep_juggle_target():
		return juggle_target
	if is_instance_valid(_swing_target) and _target_ok(_swing_target) and _swing_target.global_position.distance_to(global_position) < 5.5 and _visible_target(_swing_target):
		return _swing_target
	return soft_target()

## The launched enemy stays the target unless he lands, dies, hides, or the stick clearly points away.
func _keep_juggle_target() -> bool:
	if not is_instance_valid(juggle_target) or not _target_ok(juggle_target):
		return false
	var to := juggle_target.global_position - global_position
	if to.length() > 5.5 or not _visible_target(juggle_target):
		return false
	var wm := world_move()
	var flat := Vector3(to.x, 0, to.z)
	return wm == Vector3.ZERO or flat.length() < 0.5 or wm.angle_to(flat) < deg_to_rad(100.0)

func _age_juggle_target() -> void:
	if not is_instance_valid(juggle_target):
		juggle_target = null
	elif not _target_ok(juggle_target) or (clock - _juggle_at > 0.25 and (juggle_target as CharacterBody3D).is_on_floor()):
		juggle_target = null

# ---------- the phone's LAUNCH / SLAM button ----------
func special_kind() -> StringName:
	return &"launch" if is_on_floor() else &"slam"

## Is there something for that button to act on? (It dims otherwise; pressing it still swings.)
func special_ready() -> bool:
	if not is_on_floor():
		return true
	for n in get_tree().get_nodes_in_group("targetable"):
		var e := n as Clocker
		if e == null or e is Courier or not _target_ok(e) or e.data.poise > 0.0 or e.data.launch_mult <= 0.0 or e.state_name == &"knockdown" or e.warp_left > 0.0:
			continue
		if absf(e.global_position.y - global_position.y) < 1.55 and e.global_position.distance_to(global_position) <= SPECIAL_RANGE and _visible_target(e):
			return true
	return false

func special_down() -> void:
	if hub_mode or state_name == &"dead":
		return
	special_held = true
	_intent = special_kind()
	_attack_press_modifier = false
	_attack_press_dot = 0.0
	buffer.push(&"attack", clock)

func special_up() -> void:
	special_held = false

## Touch cancelled (pause, focus loss, resize): a LAUNCH / SLAM still waiting in the buffer is dropped too.
func special_cancel() -> void:
	special_held = false
	if _intent != &"":
		_intent = &""
		buffer.consume(&"attack", clock)

# ---------- attacks ----------
func move_dot_facing() -> float:
	var wm := world_move()
	if wm == Vector3.ZERO:
		return 0.0
	# judge back/forward against the lock target (DMC rule), not the body's current facing
	var ref := facing
	if lock_target != null and _target_ok(lock_target):
		var to := lock_target.global_position - global_position
		to.y = 0
		if to.length() > 0.1:
			ref = to.normalized()
	return wm.normalized().dot(ref)

func modifier_active() -> bool:
	return lock_target != null or input.held(&"lock_on")

func chain_prev() -> MoveData:
	return last_move

func chain_t() -> float:
	return last_move_t + (clock - last_move_end_clock)

## Which move should an Attack press start right now? null = not yet allowed (press stays buffered).
func plan_attack(prev: MoveData, t: float) -> MoveData:
	if prev != null and t > prev.total_s() + CombatConsts.CHAIN_GRACE_S:
		prev = null
	var airborne := not is_on_floor()
	if _intent != &"" and buffer.has(&"attack", clock):
		if airborne != (_intent == &"slam"):
			return null   # asked for a launch and left the ground (or the other way): never swap in another move
		if prev != null and (String(prev.id).begins_with("air_") or prev.id == &"helm_breaker") != airborne:
			prev = null
		var special: MoveData = moves[&"helm_breaker" if airborne else &"launcher"]
		return special if prev == null or t >= prev.cancel_from_s else null
	if prev != null and prev.id == &"stinger" and owns("round_trip") and not airborne and t >= prev.active_end_s():
		return moves[&"round_trip"]
	if owns("overtime") and TimeDebt.overclock and not overtime_used and not airborne and lock_target is Clocker \
			and _target_ok(lock_target) and global_position.distance_to(lock_target.global_position) < 4.0 \
			and TimeDebt.can_spend(OVERTIME_COST) and (prev == null or t >= prev.active_end_s()):
		return moves[&"overtime"]
	if prev != null:
		# a move from the other "layer" (ground move then airborne, or air move then landed) starts a fresh chain
		var prev_air := String(prev.id).begins_with("air_") or prev.id == &"helm_breaker"
		if prev_air != airborne:
			prev = null
	# Direct planning callers (tutorial/tests) still use the live gesture if
	# there is no queued attack. A real queued press owns its original direction.
	var queued := buffer.has(&"attack", clock)
	var modified := _attack_press_modifier if queued else modifier_active()
	var dot := _attack_press_dot if queued else move_dot_facing()
	var back := modified and dot < -0.5
	var fwd := modified and dot > 0.5
	var id: StringName
	if airborne:
		if back:
			id = &"helm_breaker"
		elif prev != null and (prev.id == &"air_1" or prev.id == &"air_2"):
			id = prev.cancels_into[0]
		else:
			id = &"air_1"
	else:
		if back:
			id = &"launcher"
		elif fwd:
			id = &"stinger"
		elif attack_held_t >= CombatConsts.HEAVY_HOLD_S and (prev == null or prev.id in [&"ground_1", &"gaunt_1"]):
			id = &"gaunt_heavy" if weapon == &"gauntlets" else &"heavy"
		elif weapon == &"gauntlets":
			id = prev.cancels_into[0] if prev != null and prev.id in [&"gaunt_1", &"gaunt_2"] else &"gaunt_1"
		elif prev != null and (prev.id == &"ground_1" or prev.id == &"ground_3"):
			id = prev.cancels_into[0]
		elif prev != null and prev.id == &"ground_2":
			id = &"rush_3" if t - prev.active_end_s() >= CombatConsts.RUSH_PAUSE_S else &"ground_3"
		else:
			id = &"ground_1"
	var m: MoveData = moves[id]
	if prev == null:
		return m
	if SPECIALS.has(id):
		return m if t >= prev.cancel_from_s else null
	if prev.cancels_into.has(id):
		return m if prev.can_cancel_at(t, id) else null
	return m if t >= prev.total_s() else null

func start_attack(m: MoveData) -> void:
	buffer.consume(&"attack", clock)
	_intent = &""
	if BREAK_MOVES.has(m.id):
		_break_used = true
		TimeDebt.spend(BREAK_COST)
		PopText.spawn(get_tree().current_scene, global_position + Vector3(0, 2.4, 0), "CLOCK BREAK", Color(0.40, 0.90, 1.0))
	elif m.id == &"overtime":
		overtime_used = true
		TimeDebt.spend(OVERTIME_COST)
		PopText.spawn(get_tree().current_scene, global_position + Vector3(0, 2.4, 0), "OVERTIME", Color(1.0, 0.85, 0.2))
	change_state(&"attack", {"move": m})

func face_for_attack() -> void:
	# Retarget at the start of EVERY combo beat; do not snap the camera.
	_swing_target = null
	var t := attack_target()
	_swing_target = t
	if t != null:
		snap_face(t.global_position - global_position)
		return
	var wm := world_move()
	if wm != Vector3.ZERO:
		snap_face(wm)

## Resolve the sweep as an arc of the blade, not just a small forward box.
## Existing Area3D hits and the fallback share one registry (one damage event per target/swing).
func cleave_attack(m: MoveData) -> void:
	if not is_inside_tree():
		return
	var wide := m.id in [&"ground_4", &"rush_3", &"heavy", &"gaunt_3", &"gaunt_heavy", &"air_3"]
	var reach := 2.9 if wide else 2.45
	if String(m.id).begins_with("gaunt"):
		reach *= 0.83
	if m.id in [&"launcher", &"stinger"]:
		reach = 2.35
	var cos_limit := 0.05 if wide else 0.30
	for n in get_tree().get_nodes_in_group("targetable"):
		var t := n as Node3D
		if t == null or not _target_ok(t) or not t.has_method("receive_hit"):
			continue
		var to := t.global_position - global_position
		if absf(to.y) > (1.25 if is_on_floor() else 1.8):
			continue
		var flat := Vector3(to.x, 0, to.z)
		if flat.length() > reach or (flat.length() > 0.01 and flat.normalized().dot(facing) < cos_limit):
			continue
		if not _visible_target(t) or not hitbox.registry.try_register(t):
			continue
		var i := make_info(m)
		# Push a side-hit away from the attacker while preserving the move's launch.
		i.knockback = flat.normalized() * absf(m.knockback.z) + Vector3.UP * m.knockback.y
		if t.receive_hit(i):
			_on_hitbox_hit(t, i)

func make_info(m: MoveData) -> HitInfo:
	var i := HitInfo.new()
	i.damage = m.damage * damage_mult * (fist_mult if String(m.id).begins_with("gaunt") else 1.0) * (OVERCLOCK_DAMAGE if TimeDebt.overclock else 1.0)
	i.knockback = pivot.global_basis * m.knockback
	i.launch_height = m.launch_height
	i.hitstop_s = m.hitstop_s
	i.style_points = m.style_points
	i.move_id = m.id
	i.source = self
	i.heavy = m.is_heavy_hit()
	return i

## Shared "what did the player just ask for" check for idle/run/jump/fall.
func handle_common_actions() -> bool:
	if buffer.has(&"dodge", clock) and can_dodge():
		buffer.consume(&"dodge", clock)
		change_state(&"dodge")
		return true
	if not hub_mode and buffer.has(&"attack", clock):
		var m := plan_attack(chain_prev(), chain_t())
		if m != null:
			start_attack(m)
			return true
	if buffer.has(&"jump", clock):
		if can_ground_jump():
			buffer.consume(&"jump", clock)
			left_ground_at = -9.0
			change_state(&"jump")
			return true
		if air_jumps_left > 0 and not about_to_land():
			buffer.consume(&"jump", clock)
			air_jumps_left -= 1
			change_state(&"jump")
			return true
	try_fire() # run-and-gun: shooting never blocks moving
	return false

# ---------- Tick pistol ----------
## The dodge is free on the ground; in the air it is the bought "Rewind Step", once per jump.
func can_dodge() -> bool:
	return is_on_floor() or (owns("rewind_step") and not air_dodged)

## Hold Tick for a continuous energy stream. Damage pulses at a capped fixed interval;
## the visual is one pooled beam updated per physics frame, not a new effect per frame.
func try_fire() -> bool:
	if hub_mode or not input.held(&"gun"):
		return false
	_beam_requested = true
	var pulse := fire_cd <= 0.0
	var dmg := tick_damage
	if pulse:
		fire_cd = TICK_INTERVAL
		shots_left -= 1
		if shots_left <= 0:
			shots_left = tick_mag
			# Battery and Tick Mag still matter: a charge cycle ends in one weak pulse
			# rather than a disruptive hard reload. A spare battery saves that pulse.
			if Loot.run_items.has("battery"):
				Loot.run_items.erase("battery")
				PopText.spawn(get_tree().current_scene, global_position + Vector3(0, 2.2, 0), "SPARE BATTERY", Color(0.3, 1.0, 1.0))
			else:
				dmg *= 0.5
		shots_fired += 1
	_tick_stream(pulse, dmg)
	return pulse

func aim_direction(origin: Vector3) -> Vector3:
	if is_instance_valid(lock_target) and _target_ok(lock_target):
		return (_target_point(lock_target) - origin).normalized()
	var fwd := Vector3(0, 0, -1).rotated(Vector3.UP, camera_yaw())
	if not aim_assist_enabled():
		_aim_target = null
		# Advanced play uses the center of the actual view (pitch as well as yaw).
		# Aim from the player's chest toward that point rather than from the camera;
		# the second ray in _tick_stream still collides with nearby cover.
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return fwd
		var center := get_viewport().get_visible_rect().size * 0.5
		var start := cam.project_ray_origin(center)
		var view := cam.project_ray_normal(center)
		var end := start + view * (TICK_RANGE + 8.0)
		var q := PhysicsRayQueryParameters3D.create(start, end, CombatConsts.L_WORLD | CombatConsts.L_ENEMY_HURT)
		q.collide_with_areas = true
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		var goal: Vector3 = end if hit.is_empty() else hit["position"]
		var dir := goal - origin
		return dir.normalized() if dir.dot(view) > 0.25 else view
	# Keep a visible target until it dies or leaves range. Retarget automatically then.
	if not is_instance_valid(_aim_target) or not _target_ok(_aim_target) or _aim_target.global_position.distance_to(global_position) > TICK_RANGE or not _visible_target(_aim_target):
		_aim_target = _assist_target(TICK_RANGE, fwd, false)
	if is_instance_valid(_aim_target):
		return (_target_point(_aim_target) - origin).normalized()
	return fwd

func _show_tick_beam(from: Vector3, to: Vector3) -> void:
	if not is_instance_valid(_beam):
		_beam = TickFx.make_beam()
		add_child(_beam)
	var d := to - from
	_beam.visible = d.length() > 0.02
	if not _beam.visible:
		return
	_beam.global_position = from + d * 0.5
	_beam.look_at(to, Vector3.UP if absf(d.normalized().y) < 0.99 else Vector3.RIGHT)
	_beam.scale = Vector3(1.0, 1.0, d.length())

func _hide_tick_beam() -> void:
	if is_instance_valid(_beam):
		_beam.visible = false
	_aim_target = null

func _tick_stream(pulse: bool, dmg: float) -> void:
	var origin := global_position + Vector3.UP * 1.25
	var aim := aim_direction(origin)
	# During blade recovery, preserve the stroke's pose; otherwise turn the body smoothly.
	if state_name != &"attack":
		turn_toward(aim, get_physics_process_delta_time(), 28.0)
	var q := PhysicsRayQueryParameters3D.create(origin, origin + aim * TICK_RANGE, CombatConsts.L_WORLD | CombatConsts.L_ENEMY_HURT)
	q.collide_with_areas = true
	var res := get_world_3d().direct_space_state.intersect_ray(q)
	var end := origin + aim * TICK_RANGE
	var muzzle := origin + aim * 0.7
	if not res.is_empty():
		end = res["position"]
		var hb := res["collider"] as HurtboxComponent
		if pulse and hb != null:
			var info := HitInfo.new()
			info.damage = dmg
			info.knockback = Vector3.ZERO
			info.hitstop_s = 0.0
			info.style_points = TICK_STYLE
			info.move_id = &"tick"
			info.source = self
			info.keep_airborne = true
			info.no_flinch = true
			if hb.receive_hit(info):
				hits_landed += 1
				StyleMeter.add_hit(&"tick", TICK_STYLE)
				TimeDebt.earn(0.02)
				Sfx.play(get_tree().current_scene, "hit", end, -13.0)
	if weapon == &"blade" and visual.skeleton != null:
		muzzle = visual.show_gun(aim)
	_show_tick_beam(muzzle, end)
	if _beam_audio_cd <= 0.0:
		_beam_audio_cd = 0.24
		Sfx.play(get_tree().current_scene, "shot", Vector3.INF, -11.0)

func _on_hitbox_hit(_target: Node, info: HitInfo) -> void:
	StyleMeter.add_hit(info.move_id, float(info.style_points) * (OVERCLOCK_STYLE if TimeDebt.overclock else 1.0), not is_on_floor())
	if not TimeDebt.overclock:
		TimeDebt.earn(0.08 * (1.0 + 0.25 * StyleMeter.rank_index))
	hits_landed += 1
	# only an enemy that really left the floor: a brute that shrugs it off is not juggled
	if info.launch_height > 0.0 and info.move_id == &"launcher" and _target is CharacterBody3D and (_target as CharacterBody3D).velocity.y > 0.5:
		juggle_target = _target as Node3D
		_juggle_at = clock
	HitStop.request(self, info.hitstop_s)
	if info.heavy:
		Events.camera_shake_requested.emit(0.14, 0.18)

# ---------- being hit ----------
func is_invulnerable() -> bool:
	return state_name == &"dodge" and state.get("t") < (CombatConsts.DODGE_INVULN_S if dodge_chain < 3 else 0.1)

func receive_hit(info: HitInfo) -> bool:
	if state_name == &"dead" or (state_name == &"attack" and current_move_id == &"overtime"):
		return false
	if is_invulnerable():
		var d: float = state.get("t")
		if d <= (CombatConsts.PERFECT_DODGE_S if dodge_chain < 3 else 0.04) and not state.get("perfect_done"):
			state.set("perfect_done", true)
			TimeDebt.slow_mo(0.5, 1.0)
			TimeDebt.refund_debt(1.0)
			StyleMeter.add_bonus(StyleMeter.PERFECT_DODGE_BONUS)
			Events.perfect_dodge.emit()
			PopText.spawn(get_tree().current_scene, global_position + Vector3(0, 2.3, 0), "SECOND SAVED", Color(0.3, 1.0, 1.0))
			visual.flash(0.25, Color(0.3, 1.0, 1.0))
		return false
	health.damage(info.damage)
	StyleMeter.player_hit()
	Events.hit_landed.emit(info.source, self, info.damage)
	visual.flash()
	HitSpark.spawn(get_tree().current_scene, global_position + Vector3(0, 1.1, 0), Color(1, 0.4, 0.3))
	Events.camera_shake_requested.emit(0.08, 0.15)
	if info.no_flinch and not health.is_dead():   # cold water: it hurts, it does not stop you
		return true
	HitStop.request(self, info.hitstop_s)
	velocity = Vector3(info.knockback.x, maxf(info.knockback.y, 0.0), info.knockback.z)
	if health.is_dead():
		return true
	change_state(&"hitstun", {"info": info})
	return true

func _on_died() -> void:
	Events.player_died.emit()
	change_state(&"dead")

func respawn() -> void:
	global_transform = spawn_transform
	velocity = Vector3.ZERO
	health.heal_full()
	last_move = null
	buffer.clear()
	_intent = &""
	special_held = false
	juggle_target = null
	set_lock(null)
	heal_t = -1.0
	StyleMeter.reset()
	shots_left = tick_mag
	_break_used = false
	_hide_tick_beam()
	change_state(&"idle")
	respawned.emit()
