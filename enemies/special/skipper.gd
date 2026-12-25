class_name Skipper
extends Clocker
## Skips a moment: vanishes, stands behind you, then swings. The ring on the floor shows where before the blade moves.
var skips: int = 0

func _ready() -> void:
	super()
	windup_started.connect(func(_m: MoveData) -> void: skip())

func skip() -> void:
	if get_player() == null:
		return
	skips += 1
	var root := get_tree().current_scene
	_puff()
	Sfx.play(root, "blink", global_position)
	global_position = spot_behind_player(1.9) + Vector3(0, 0.05, 0)
	velocity = Vector3.ZERO
	var to := flat_to_player()
	if to.length() > 0.05:
		pivot.rotation.y = atan2(-to.x, -to.z)
	FloorMark.circle(root, global_position, 2.2, data.telegraph_color, data.swipe.startup_s)
	_puff()

func _puff() -> void:
	for i in 2:
		HitSpark.spawn(get_tree().current_scene, global_position + Vector3(0, 0.6 + 0.7 * i, 0), Color(0.75, 0.45, 1.0), 1.4)
