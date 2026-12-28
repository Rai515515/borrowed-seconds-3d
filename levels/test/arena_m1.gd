extends Node3D
## M1a test arena: 30x30 m floor, cover boxes, player + 3 dummies, keys help + debug line.
@onready var player: Player = $Player
@onready var rig: CameraRig = $CameraRig
@onready var label: Label = $UI/Help

const MISSION_SCENE := "res://levels/missions/mission_01.tscn"
var hud: Hud

func _ready() -> void:
	hud = (load("res://ui/hud/hud.tscn") as PackedScene).instantiate()
	add_child(hud)
	hud.bind_player(player)
	hud.help_label.visible = false # this arena has its own help text
	StyleMeter.reset()
	rig.target = player
	rig.global_position = player.global_position + Vector3(0, rig.pivot_height, 0)
	label.text = "WASD move  Space jump  J attack (tap x4 / hold = heavy)  Shift dodge  Q lock-on\n" \
		+ "Lock (Q) + S + J = launcher (hold J to follow up, then J J J in the air)   Lock + W + J = stinger\n" \
		+ "In the air: Lock + S + J = helm breaker   Arrow keys / mouse (click) = camera   Pad: X attack, A jump, B dodge, RB lock\n" \
		+ "K (hold) = Tick energy stream (Pad Y)   F2 = back to Mission 1"

func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_F2:
		get_tree().change_scene_to_file(MISSION_SCENE)

func _process(_d: float) -> void:
	var lt := "-" if player.lock_target == null else str(player.lock_target.name)
	$UI/Debug.text = "state: %s   move: %s   lock: %s   hp: %d   world_scale: %.1f" % [
		player.state_name, player.current_move_id, lt, player.health.current, TimeDebt.world_scale]

func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_B and not has_node("Shop"):
		var s := Shop.open(self)
		s.name = "Shop"
		s.closed.connect(func() -> void: get_node("Player").apply_loadout())
