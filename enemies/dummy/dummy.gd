class_name Dummy
extends CharacterBody3D
## Training dummy: reacts to hits (hitstun, launch, juggle, knockdown), swings every few seconds with a red
## telegraph, respawns after death. Reads TimeDebt.world_scale (so perfect-dodge slow-mo slows it).
enum S { IDLE, TELEGRAPH, SWING, RECOVER, HITSTUN, AIR, KNOCKDOWN, GETUP, DEAD }
const TELEGRAPH_S := 0.6
const SWING_S := 0.2
const RECOVER_S := 0.5

@export var auto_swing: bool = true
@export var swing_interval: float = 3.0
@onready var pivot: Node3D = $Pivot
@onready var visual: PlayerVisual = $Pivot/Visual
@onready var hitbox: HitboxComponent = $Pivot/Hitbox
@onready var health: HealthComponent = $Health

var state: S = S.IDLE
var st: float = 0.0
var swing_timer: float = 2.0
var juggle_left: float = 0.0
var frozen: bool = false
var spawn_pos: Vector3
var hits_taken: int = 0
var air_time: float = 0.0
var hitstun_dur: float = 0.35

func _ready() -> void:
	add_to_group("targetable")
	hitbox.hit.connect(func(_t: Node, info: HitInfo) -> void: HitStop.request(self, info.hitstop_s))
	spawn_pos = global_position
	_enter(S.IDLE)

func is_alive() -> bool:
	return state != S.DEAD

func set_frozen(on: bool) -> void:
	frozen = on
	visual.set_frozen(on)

func _enter(s: S) -> void:
	state = s
	st = 0.0
	hitbox.set_active(false)
	visual.set_glow(Color(0, 0, 0, 0))
	match s:
		S.IDLE:
			visual.play(&"Idle")
			swing_timer = swing_interval
		S.TELEGRAPH:
			visual.play_fit(&"Sword_Attack", TELEGRAPH_S + SWING_S + RECOVER_S)
			visual.set_glow(Color(1, 0.1, 0.05, 0.7))
		S.SWING:
			var info := HitInfo.new()
			info.damage = 10.0
			info.knockback = pivot.global_basis * Vector3(0, 0, -4)
			info.hitstop_s = 0.08
			info.source = self
			hitbox.begin_swing(info)
			hitbox.set_active(true)
		S.HITSTUN:
			visual.play_fit(&"Hit_Chest", hitstun_dur)
		S.AIR:
			visual.play(&"Jump")
		S.KNOCKDOWN:
			visual.play_fit(&"Death01", 1.2)
		S.GETUP:
			visual.play_fit(&"Sitting_Exit", 0.6)
		S.DEAD:
			visual.play_fit(&"Death01", 1.4)

func _physics_process(delta: float) -> void:
	if frozen:
		return
	var d := delta * TimeDebt.world_scale
	st += d
	if juggle_left > 0.0:
		juggle_left -= d
	if is_on_floor():
		air_time = 0.0
		if velocity.y <= 0.0:
			velocity.y = -0.5
	else:
		air_time += delta
		var g := CombatConsts.GRAVITY * (CombatConsts.JUGGLE_GRAVITY_SCALE if juggle_left > 0.0 else 1.0)
		velocity.y -= g * d
	# horizontal friction (not while swinging in place)
	var h := Vector3(velocity.x, 0, velocity.z).move_toward(Vector3.ZERO, (6.0 if state == S.AIR else 25.0) * d)
	velocity.x = h.x
	velocity.z = h.z
	match state:
		S.IDLE:
			_face_player(d)
			if auto_swing:
				swing_timer -= d
				if swing_timer <= 0.0:
					_enter(S.TELEGRAPH)
		S.TELEGRAPH:
			_face_player(d)
			if st >= TELEGRAPH_S:
				_enter(S.SWING)
		S.SWING:
			if st >= SWING_S:
				_enter(S.RECOVER)
		S.RECOVER:
			if st >= RECOVER_S:
				_enter(S.IDLE)
		S.HITSTUN:
			if st >= hitstun_dur:
				_enter(S.IDLE if is_on_floor() else S.AIR)
		S.AIR:
			if is_on_floor() and st > 0.05 and velocity.y <= 0.0:
				velocity.x = 0.0
				velocity.z = 0.0
				_enter(S.KNOCKDOWN)
		S.KNOCKDOWN:
			if st >= 0.9:
				_enter(S.GETUP)
		S.GETUP:
			if st >= 0.6:
				_enter(S.IDLE)
		S.DEAD:
			if is_on_floor() and st >= 2.0:
				_respawn()
	move_and_slide()

func _face_player(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p == null:
		return
	var to := p.global_position - global_position
	var want := atan2(-to.x, -to.z)
	pivot.rotation.y = lerp_angle(pivot.rotation.y, want, 1.0 - exp(-8.0 * delta))

func receive_hit(info: HitInfo) -> bool:
	if state == S.DEAD or state == S.KNOCKDOWN or state == S.GETUP:
		return false
	var was_airborne := not is_on_floor()
	health.damage(info.damage)
	hits_taken += 1
	Events.hit_landed.emit(info.source, self, info.damage)
	visual.flash()
	HitSpark.spawn(get_tree().current_scene, global_position + Vector3(0, 1.1, 0))
	HitStop.request(self, info.hitstop_s)
	if info.no_flinch:
		if health.is_dead():
			Events.enemy_died.emit(self)
			_enter(S.DEAD)
		elif was_airborne:
			juggle_left = CombatConsts.JUGGLE_TIME_S
			velocity.y = maxf(velocity.y, -1.0)
		return true
	hitbox.set_active(false)
	var kb := info.knockback
	velocity.x = kb.x
	velocity.z = kb.z
	if info.launch_height > 0.0:
		velocity.y = maxf(velocity.y, sqrt(2.0 * CombatConsts.GRAVITY * info.launch_height))
	elif kb.y < 0.0:
		velocity.y = kb.y
	if was_airborne:
		juggle_left = CombatConsts.JUGGLE_TIME_S
	if health.is_dead():
		Events.enemy_died.emit(self)
		_enter(S.DEAD)
	elif velocity.y > 0.5 or was_airborne:
		_enter(S.AIR)
	else:
		hitstun_dur = 0.5 if kb.length() >= 8.0 else 0.35
		_enter(S.HITSTUN)
	return true

func _respawn() -> void:
	global_position = spawn_pos
	velocity = Vector3.ZERO
	health.heal_full()
	_enter(S.IDLE)
