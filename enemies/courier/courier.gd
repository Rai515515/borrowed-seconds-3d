class_name Courier
extends Clocker
## A runner with the Debtor's ledger chip. Never attacks. Flees along `path`; 6 Tick tags stop it.
signal caught
signal escaped
const SPEED := 6.5
const WAKE_DISTANCE := 11.0
var path: Array[Vector3] = [Vector3(0, 0, -27), Vector3(-4, 0, -34), Vector3(4, 0, -39), Vector3(-4, 0, -45), Vector3(0, 0, -49.5)]
var leg: int = 0
var running_away: bool = false

func _ready() -> void:
	super()
	health.max_health = 6.0
	health.current = 6.0
	visual.apply_tint(Color(0.3, 1.4, 1.8))
	pivot.scale = Vector3.ONE * 0.8
	collision_layer = 0   # does not body-block

func _physics_process(delta: float) -> void:
	dt = delta * TimeDebt.world_scale
	var p := get_player()
	var want := Vector3.ZERO
	if not running_away:
		running_away = p != null and flat_to_player().length() < WAKE_DISTANCE
		visual.play(&"Idle")
	if running_away and not _dead:
		var to := path[leg] - global_position
		to.y = 0
		if to.length() < 1.2:
			leg += 1
			if leg >= path.size():
				_leave(false)
				return
		want = steer(path[leg]) * SPEED
		face(want, 12.0)
		visual.play(&"Sprint")
	velocity.x = want.x * TimeDebt.world_scale
	velocity.z = want.z * TimeDebt.world_scale
	velocity.y = -0.5 if is_on_floor() else velocity.y - CombatConsts.GRAVITY * dt
	move_and_slide()

func receive_hit(info: HitInfo) -> bool:
	if _dead or info.move_id != &"tick":
		return false
	running_away = true
	health.damage(1.0)
	visual.flash(0.06, Color(1.0, 1.0, 0.4, 0.8))
	PopText.spawn(get_tree().current_scene, global_position + Vector3(0, 2.0, 0), "%d/6" % int(6.0 - health.current), Color(1.0, 0.9, 0.3))
	if health.is_dead():
		_leave(true)
	return true

func _leave(was_caught: bool) -> void:
	_dead = true
	remove_from_group("targetable")
	HitSpark.spawn(get_tree().current_scene, global_position + Vector3(0, 1.0, 0), Color(0.2, 0.95, 1.0), 2.5)
	if was_caught:
		caught.emit()
	else:
		escaped.emit()
	queue_free()
