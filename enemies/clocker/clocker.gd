class_name Clocker
extends CharacterBody3D
## Clocker: melee grunt. Node-based state machine under $States (idle, approach, circle, windup, strike, recover,
## hitstun, airborne, knockdown, dead). Everything is scaled by TimeDebt.world_scale (perfect-dodge slow-mo).
## "swipe" / "lunge" are the same WindUp -> Strike states fed a different MoveData (data/enemies/clocker.tres).
signal windup_started(move: MoveData)
signal strike_started(move: MoveData)
signal died(who: Clocker)

@export var data: EnemyData = preload("res://data/enemies/clocker.tres")
## seconds into the Sword_Attack clip where the blow visibly lands (the wind-up is played so it lines up)
@export var hit_frame_s: float = 0.42
## Model swap for the data-driven variants (Rusher, Winder): same skeleton + UAL clips, new glb (A2/A3).
@export var model_override: PackedScene

func _own() -> PackedScene:
	return GearKit.own_model(String(data.id), "boss" if self is Collector else "enemy")

func _enter_tree() -> void:
	var own := _own() if data.gear != "" else null
	_has_own = own != null
	if _has_own:
		model_override = own
	if model_override != null:
		var v := get_node_or_null("Pivot/Visual") as PlayerVisual
		if v != null:
			v.model = model_override

var _has_own: bool = false       # Duet's own model is in: no stand-in tint or outfit
var elite: bool = false
var poise_hurt: float = 0.0
var _poise_t: float = 0.0

## A tougher copy with a golden glow: bigger, harder to stop, worth more. Call right after adding it to the tree.
func make_elite() -> void:
	elite = true
	data = data.duplicate() as EnemyData
	data.chips *= 3
	data.poise = maxf(data.poise, 45.0)
	data.body_scale *= 1.18
	pivot.scale = Vector3.ONE * data.body_scale
	health.max_health *= 2.0
	health.heal_full()
	visual.apply_tint((Color.WHITE if _has_own else data.tint) * Color(1.25, 1.05, 0.62))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.8, 0.35)
	l.light_energy = 1.2
	l.omni_range = 3.0
	pivot.add_child(l)
	l.position.y = 1.4

@onready var pivot: Node3D = $Pivot
@onready var visual: PlayerVisual = $Pivot/Visual
@onready var hitbox: HitboxComponent = $Pivot/Hitbox
@onready var hurtbox: HurtboxComponent = $Hurtbox
@onready var health: HealthComponent = $Health
@onready var agent: NavigationAgent3D = $Nav

var states: Dictionary = {}
var state: EnemyState
var state_name: StringName = &""
var frozen: bool = false
var dt: float = 0.0              # this frame's delta x world_scale
var clock: float = 0.0           # scaled seconds alive
var juggle_left: float = 0.0
var air_time: float = 0.0
var air_time_total: float = 0.0   # for tests: seconds spent off the floor in the current launch
var warp_left: float = 0.0
var circle_dir: float = 1.0
var attack_cooldown: float = 0.0
var hits_taken: int = 0
var attacks_started: int = 0
var player: Player
var dmg_mult: float = 1.0        # later missions hit harder
var _nav_t: float = 0.0
var _dead: bool = false

func _ready() -> void:
	if data.gear != "" and not _has_own:
		visual.wear(data.gear)
	if data.tint != Color(1, 1, 1, 1) and not _has_own:   # tints were for the stand-in bodies
		visual.apply_tint(data.tint)
	visual.glow_color = data.telegraph_color
	if data.body_scale != 1.0:
		pivot.scale = Vector3.ONE * data.body_scale
	if data.id in [&"echo", &"pawnbroker"]:                # one learned to walk from him, the other wears shoes
		visual.walks_like("ground")
	else:
		visual.walks_like("step_big" if data.body_scale >= 1.2 or self is Collector else "step_mech", -5.0)
	add_to_group("targetable")
	add_to_group("clockers")
	health.max_health = data.max_hp
	health.current = data.max_hp
	circle_dir = 1.0 if randf() < 0.5 else -1.0
	for s in $States.get_children():
		var es := s as EnemyState
		es.enemy = self
		states[StringName(String(s.name).to_lower())] = es
	hitbox.hit.connect(func(_t: Node, info: HitInfo) -> void: HitStop.request(self, info.hitstop_s))
	agent.path_desired_distance = 0.6
	agent.target_desired_distance = 1.0
	_nav_t = randf() * 0.3
	change_state(&"idle")

func is_alive() -> bool:
	return not _dead

func director() -> EnemyDirector:
	return get_tree().get_first_node_in_group("enemy_director") as EnemyDirector

func get_player() -> Player:
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Player
	return player

## Cyan flash + short pause while the enemy "warps in".
func warp_in(seconds: float = 0.5) -> void:
	warp_left = seconds
	visual.flash(seconds, Color(0.2, 0.95, 1.0))

func set_frozen(on: bool) -> void:
	frozen = on
	visual.set_frozen(on)

func change_state(n: StringName, args: Dictionary = {}) -> void:
	if state != null:
		state.exit()
	state_name = n
	state = states[n]
	state.enter(args)

const MAX_LAUNCH := 6.0          # nobody is juggled higher than this above the ground he left
var ground_y: float = 0.0
var _prev_pos: Vector3
var _cur_pos: Vector3

func _process(_delta: float) -> void:
	if _prev_pos.distance_squared_to(_cur_pos) > 1.0 or _cur_pos.distance_squared_to(global_position) > 0.0001:
		pivot.position = Vector3.ZERO
	else:
		pivot.position = _prev_pos.lerp(_cur_pos, Engine.get_physics_interpolation_fraction()) - global_position

func time_scale_here() -> float:
	return TimeDebt.enemy_scale_at(global_position)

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
	if juggle_left > 0.0:
		juggle_left -= dt
	if is_on_floor():
		ground_y = global_position.y
		air_time = 0.0
		if velocity.y <= 0.0:
			velocity.y = -0.5
	else:
		air_time += delta
		air_time_total += delta
		var g := CombatConsts.GRAVITY * (CombatConsts.JUGGLE_GRAVITY_SCALE if juggle_left > 0.0 else 1.0)
		velocity.y -= g * dt
	state.physics_update(dt)
	# velocity is in "world" m/s; the world runs at s x real time
	if velocity.y > 0.0 and global_position.y > ground_y + MAX_LAUNCH:
		velocity.y = 0.0
	velocity *= s
	StepUp.assist(self, delta)
	move_and_slide()
	velocity /= s
	visual.tempo = s
	_cur_pos = global_position

# ---------- helpers for states ----------
func friction(rate: float) -> void:
	var h := Vector3(velocity.x, 0, velocity.z).move_toward(Vector3.ZERO, rate * dt)
	velocity.x = h.x
	velocity.z = h.z

func flat_to_player() -> Vector3:
	var p := get_player()
	if p == null:
		return Vector3.ZERO
	var to := p.global_position - global_position
	to.y = 0
	return to

func face(dir: Vector3, rate: float = -1.0) -> void:
	if dir.length() < 0.001:
		return
	var want := atan2(-dir.x, -dir.z)
	var r := data.turn_rate if rate < 0.0 else rate
	pivot.rotation.y = lerp_angle(pivot.rotation.y, want, 1.0 - exp(-r * dt))

func facing() -> Vector3:
	return Vector3(-sin(pivot.rotation.y), 0, -cos(pivot.rotation.y))

## One hit of an area attack (spin, slam, boss moves): everyone within `radius` of `from`.
func area_hit(move: MoveData, from: Vector3, radius: float) -> bool:
	var p := get_player()
	if p == null:
		return false
	var to := p.global_position - from
	if Vector2(to.x, to.z).length() > radius + 0.3 or to.y > 1.4:
		return false
	return p.receive_hit(make_info(move, Vector3(to.x, 0, to.z)))

## HitInfo for an attack; knockback points along `dir` (default: the way we face).
func make_info(move: MoveData, dir: Vector3 = Vector3.ZERO) -> HitInfo:
	var i := HitInfo.new()
	i.damage = move.damage * dmg_mult
	var b := pivot.global_basis.orthonormalized()
	if dir.length() > 0.05:
		b = Basis(Vector3.UP, atan2(-dir.x, -dir.z))
	i.knockback = b * move.knockback
	i.hitstop_s = move.hitstop_s
	i.move_id = move.id
	i.source = self
	i.heavy = move.is_heavy_hit()
	return i

func can_see_player() -> bool:
	var p := get_player()
	if p == null:
		return false
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.2, 0), p.global_position + Vector3(0, 1.0, 0), CombatConsts.L_WORLD)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

## Walk direction toward `target`: nav path if one exists, else straight; then side-step walls, then spread from friends.
func steer(target: Vector3) -> Vector3:
	var direct := target - global_position
	direct.y = 0
	var dir := direct.normalized() if direct.length() > 0.01 else Vector3.ZERO
	_nav_t -= dt
	if _nav_t <= 0.0:
		_nav_t = 0.3
		agent.target_position = target
	if NavigationServer3D.map_get_iteration_id(agent.get_navigation_map()) > 0 and not agent.is_navigation_finished():
		var nxt := agent.get_next_path_position() - global_position
		nxt.y = 0
		if nxt.length() > 0.2:
			dir = nxt.normalized()
	dir = _sidestep_walls(dir)
	return dir

func _sidestep_walls(dir: Vector3) -> Vector3:
	if dir == Vector3.ZERO:
		return dir
	var space := get_world_3d().direct_space_state
	for ang in [0.0, 0.9, -0.9, 1.7, -1.7]:
		var d := dir.rotated(Vector3.UP, ang)
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.6, 0), global_position + Vector3(0, 0.6, 0) + d * 1.3, CombatConsts.L_WORLD)
		if space.intersect_ray(q).is_empty():
			return d
	return dir

func separation() -> Vector3:
	var push := Vector3.ZERO
	for n in get_tree().get_nodes_in_group("clockers"):
		var o := n as Clocker
		if o == null or o == self or o._dead:
			continue
		var away := global_position - o.global_position
		away.y = 0
		var d := away.length()
		if d < 1.6 and d > 0.001:
			push += away.normalized() * (1.6 - d)
	return push

func release_token() -> void:
	var d := director()
	if d != null:
		d.release_token(self)

# ---------- being hit ----------
func receive_hit(info: HitInfo) -> bool:
	if _dead or state_name == &"knockdown" or warp_left > 0.0:
		return false
	var was_airborne := not is_on_floor()
	health.damage(info.damage)
	hits_taken += 1
	Events.hit_landed.emit(info.source, self, info.damage)
	visual.flash(0.05, Color(1.0, 0.9, 0.75, 0.3))   # a blink, not a solid orange figure (D12)
	visual.lean(0.4 if info.heavy else 0.22)
	HitSpark.spawn(get_tree().current_scene, global_position + Vector3(0, 1.1, 0), Color(1.0, 0.85, 0.4), 2.0 if info.heavy or info.launch_height > 0.0 else 1.0)
	HitStop.request(self, info.hitstop_s)
	if health.is_dead():
		_die(info)
		return true
	if info.no_flinch or _shrugs_off(info):
		# Tick: no stagger on the ground; in the air it keeps the enemy floating
		if was_airborne:
			juggle_left = CombatConsts.JUGGLE_TIME_S
			velocity.y = maxf(velocity.y, -1.0)
		return true
	hitbox.set_active(false)
	release_token()
	var kb := info.knockback
	velocity.x = kb.x
	velocity.z = kb.z
	if info.launch_height > 0.0:
		velocity.y = maxf(velocity.y, sqrt(2.0 * CombatConsts.GRAVITY * info.launch_height * data.launch_mult))
	elif kb.y < 0.0:
		velocity.y = kb.y
	if was_airborne:
		juggle_left = CombatConsts.JUGGLE_TIME_S
	if velocity.y > 0.5 or was_airborne:
		change_state(&"airborne")
	else:
		change_state(&"hitstun", {"long": kb.length() >= 8.0})
	return true

## Brutes and elites keep walking through light hits; the damage still counts, and enough of it staggers them.
func _shrugs_off(info: HitInfo) -> bool:
	if data.poise <= 0.0 or not is_on_floor() or state_name in [&"hitstun", &"airborne"]:
		return false
	if clock - _poise_t > 2.5:
		poise_hurt = 0.0
	_poise_t = clock
	poise_hurt += info.damage * (2.5 if info.heavy or info.launch_height > 0.0 else 1.0)
	if poise_hurt < data.poise:
		return true
	poise_hurt = 0.0
	return false

## A spot 1.8 m behind the player that is not inside a wall (blinkers use it).
func spot_behind_player(dist: float = 1.8) -> Vector3:
	var p := get_player()
	var at := p.global_position
	for d in [-p.facing, p.facing, p.facing.rotated(Vector3.UP, PI / 2), p.facing.rotated(Vector3.UP, -PI / 2)]:
		var spot: Vector3 = at + d * dist
		var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 1, 0), spot + Vector3(0, 1, 0) + d * 0.4, CombatConsts.L_WORLD)
		var down := PhysicsRayQueryParameters3D.create(spot + Vector3(0, 1, 0), spot + Vector3(0, -1.5, 0), CombatConsts.L_WORLD)
		var space := get_world_3d().direct_space_state
		var floor_hit := space.intersect_ray(down)
		if space.intersect_ray(q).is_empty() and not floor_hit.is_empty():
			return floor_hit["position"]
	return global_position

## Test/dev helper: a normal hit that kills.
func debug_kill() -> void:
	var i := HitInfo.new()
	i.damage = 99999.0
	i.hitstop_s = 0.0
	warp_left = 0.0
	receive_hit(i)

func _die(info: HitInfo) -> void:
	if _dead:
		return
	_dead = true
	remove_from_group("targetable")
	hitbox.set_active(false)
	release_token()
	var kb := info.knockback
	velocity.x = kb.x
	velocity.z = kb.z
	Events.enemy_died.emit(self)
	died.emit(self)
	change_state(&"dead")
