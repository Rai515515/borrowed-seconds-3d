class_name Pinger
extends Clocker
## Pinger drone. The body's origin hovers 0.95 m BELOW the drone, so lock-on, Tick aim and the sword treat it
## like any other enemy. Keeps 8-12 m away, charges its lens, fires a slow homing orb (every 3rd volley: 3).
## Two Ticks knock it to the floor for 2 s, where it can be juggled.
const HOVER := 1.65           # origin height above the floor (drone centre = HOVER + 0.95 = 2.6)
const TICKS_TO_FALL := 2
const DOWN_S := 2.0
var floor_y: float = 0.0
var volleys: int = 0
var tick_hits: int = 0
var _tick_t: float = 0.0
var _bob: float = 0.0
var rotor: Node3D
var orbs_fired: int = 0
var knockdowns: int = 0

func _ready() -> void:
	super()
	_bob = randf() * TAU
	rotor = visual.find_child("rotor", true, false) as Node3D

## Also a flying target for the juggle code.
func is_on_ground() -> bool:
	return state_name == &"knockdown" and is_on_floor()

func warp_in(seconds: float = 0.5) -> void:
	super(seconds)
	floor_y = _floor_below()
	global_position.y = floor_y + HOVER

func _floor_below() -> float:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 2.0, 0), global_position + Vector3(0, -8, 0), CombatConsts.L_WORLD)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r["position"].y if not r.is_empty() else global_position.y

func _physics_process(delta: float) -> void:
	pivot.position = Vector3.ZERO
	_prev_pos = global_position
	_cur_pos = global_position
	if frozen:
		return
	var s := time_scale_here()
	dt = delta * s
	clock += dt
	if warp_left > 0.0:
		warp_left -= dt
	attack_cooldown = maxf(attack_cooldown - dt, 0.0)
	juggle_left = maxf(juggle_left - dt, 0.0)
	if _tick_t > 0.0:
		_tick_t -= dt
		if _tick_t <= 0.0:
			tick_hits = 0
	if rotor != null and state_name != &"knockdown":
		rotor.rotate_y(20.0 * dt)
	if state_name == &"knockdown" or state_name == &"dead":
		var g := CombatConsts.GRAVITY * (CombatConsts.JUGGLE_GRAVITY_SCALE if juggle_left > 0.0 else 1.0)
		velocity.y = -0.5 if is_on_floor() and velocity.y <= 0.0 else velocity.y - g * dt
	else:
		# hover: bob around the target height
		var want_y := floor_y + HOVER + sin(clock * 2.3 + _bob) * 0.15
		velocity.y = move_toward(velocity.y, clampf((want_y - global_position.y) * 4.0, -5.0, 5.0), 20.0 * dt)
	state.physics_update(dt)
	if velocity.y > 0.0 and global_position.y > floor_y + MAX_LAUNCH:
		velocity.y = 0.0
	velocity *= s
	move_and_slide()
	velocity /= s
	visual.tempo = s
	_cur_pos = global_position

func receive_hit(info: HitInfo) -> bool:
	if not is_alive() or warp_left > 0.0:
		return false
	health.damage(info.damage)
	hits_taken += 1
	Events.hit_landed.emit(info.source, self, info.damage)
	visual.flash(0.05, Color(1.0, 0.9, 0.75, 0.3))   # a blink, not a solid orange figure (D12)
	HitSpark.spawn(get_tree().current_scene, global_position + Vector3(0, 0.95, 0))
	HitStop.request(self, info.hitstop_s)
	if health.is_dead():
		_die(info)
		return true
	var down := state_name == &"knockdown"
	if info.move_id == &"tick":
		tick_hits += 1
		_tick_t = 1.5
		if not down and tick_hits >= TICKS_TO_FALL:
			knock_down()
		elif down and not is_on_floor():
			juggle_left = CombatConsts.JUGGLE_TIME_S
			velocity.y = maxf(velocity.y, -1.0)
		return true
	velocity = info.knockback
	if info.launch_height > 0.0:
		velocity.y = sqrt(2.0 * CombatConsts.GRAVITY * info.launch_height * data.launch_mult)
	if down:
		juggle_left = CombatConsts.JUGGLE_TIME_S
		state.t = minf(state.t, 0.5)
	elif info.launch_height > 0.0 or info.heavy:
		knock_down()
	return true

func knock_down() -> void:
	tick_hits = 0
	knockdowns += 1
	release_token()
	change_state(&"knockdown")
