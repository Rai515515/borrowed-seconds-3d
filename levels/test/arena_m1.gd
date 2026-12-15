extends Node3D
## M1a test arena: 30x30 m floor, cover boxes, player + 3 dummies, keys help + debug line.
@onready var player: Player = $Player
@onready var rig: CameraRig = $CameraRig
@onready var label: Label = $UI/Help

func _ready() -> void:
	rig.target = player
	rig.global_position = player.global_position + Vector3(0, rig.pivot_height, 0)
	label.text = "WASD move  Space jump  J attack (tap x4 / hold = heavy)  Shift dodge  Q lock-on\n" \
		+ "Lock (Q) + S + J = launcher (hold J to follow up, then J J J in the air)   Lock + W + J = stinger\n" \
		+ "In the air: Lock + S + J = helm breaker   Arrow keys / mouse (click) = camera   Pad: X attack, A jump, B dodge, RB lock"

func _process(_d: float) -> void:
	var lt := "-" if player.lock_target == null else str(player.lock_target.name)
	$UI/Debug.text = "state: %s   move: %s   lock: %s   hp: %d   world_scale: %.1f" % [
		player.state_name, player.current_move_id, lt, player.health.current, TimeDebt.world_scale]
