extends Node3D
## Night Market hub (Draft 3). H4: level, lights, rain, camera, player. H5: spawn, title card into
## Mission 1, F2 / training door into the training arena. Exit street marker -> FIRST LOAN card -> mission.
## No enemies, no Seconds drain, no lock-on / Overclock / Tick here (player.hub_mode).
const MISSION_SCENE := "res://levels/missions/mission_01.tscn"
const TRAINING_SCENE := "res://levels/test/arena_m1.tscn"
const CARD_HOLD := 1.1          # seconds the FIRST LOAN title card stays before the mission loads
const DOOR_RADIUS := 1.6        # metres (x/z) in front of training_door that starts the training arena
const LIGHT_COLORS := {"cyan": Color(0.0, 0.85, 1.0), "magenta": Color(1.0, 0.15, 0.7),
	"amber": Color(1.0, 0.6, 0.2), "green": Color(0.3, 1.0, 0.4), "purple": Color(0.62, 0.3, 1.0)}
var level: Node3D
var player: Player
var rig: CameraRig
var _entry: Node3D
var _door: Node3D
var _busy: bool = false        # leaving the hub (title card / scene change in flight)

func _ready() -> void:
	level = $Level
	player = $Player
	rig = $CameraRig
	CameraRig.setup_level_layers(level)
	CameraRig.setup_level_fade(level)
	_make_lights()
	_entry = level.get_node_or_null("mission_01_entry") as Node3D
	_door = level.get_node_or_null("training_door") as Node3D
	# "Return to the Night Market" sets hub_spawn = from_mission before it changes scene
	var from_mission := String(get_tree().root.get_meta("hub_spawn", "")) == "from_mission"
	if get_tree().root.has_meta("hub_spawn"):
		get_tree().root.remove_meta("hub_spawn")
	var sp := level.get_node("spawn_player_from_mission" if from_mission else "spawn_player") as Node3D
	player.global_position = sp.global_position + Vector3(0, 0.05, 0)
	player.spawn_transform = player.global_transform
	player.hub_mode = true
	rig.target = player
	rig.global_position = player.global_position + Vector3(0, rig.pivot_height, 0)
	GameState.set_state(&"hub")

## One OmniLight3D per light_<colour>_NN marker: colour from the name, energy 2.5, range 11, no shadows.
func _make_lights() -> void:
	for n in level.get_children():
		if not String(n.name).begins_with("light_"):
			continue
		var parts := String(n.name).split("_")
		var col: Color = LIGHT_COLORS.get(parts[1], Color.WHITE)
		var l := OmniLight3D.new()
		l.name = "Omni_" + String(n.name)
		l.light_color = col
		l.light_energy = 2.5
		l.omni_range = 11.0
		l.shadow_enabled = false
		level.add_child(l)
		l.global_position = (n as Node3D).global_position

func _physics_process(_delta: float) -> void:
	if _busy or player == null:
		return
	var p := player.global_position
	# mission_01_entry is a cube marker: its scale is the half size (3.5 x 1.5 x 1.5)
	if _entry != null:
		var d := p - _entry.global_position
		if absf(d.x) <= _entry.scale.x and absf(d.z) <= _entry.scale.z:
			_play_title_card("FIRST LOAN", MISSION_SCENE)
			return
	if _door != null:
		var dd := p - _door.global_position
		if Vector2(dd.x, dd.z).length() <= DOOR_RADIUS:
			_leave(TRAINING_SCENE)

func _leave(next_scene: String) -> void:
	if _busy:
		return
	_busy = true
	get_tree().change_scene_to_file(next_scene)

## Short title card (dark cover + big name) that fades in, holds, then loads the next scene.
func _play_title_card(title: String, next_scene: String) -> void:
	if _busy:
		return
	_busy = true
	var cl := CanvasLayer.new()
	cl.layer = 50
	add_child(cl)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.05, 0.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(bg)
	var lbl := Label.new()
	lbl.text = title
	lbl.add_theme_font_size_override("font_size", 76)
	lbl.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	lbl.add_theme_constant_override("outline_size", 8)
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	lbl.set_anchors_preset(Control.PRESET_CENTER)
	lbl.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lbl.grow_vertical = Control.GROW_DIRECTION_BOTH
	lbl.modulate.a = 0.0
	cl.add_child(lbl)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(bg, "color:a", 1.0, 0.35)
	tw.tween_property(lbl, "modulate:a", 1.0, 0.45).set_delay(0.25)
	tw.chain().tween_interval(CARD_HOLD)
	tw.chain().tween_callback(func() -> void: get_tree().change_scene_to_file(next_scene))

func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_F2:
		_leave(TRAINING_SCENE)
