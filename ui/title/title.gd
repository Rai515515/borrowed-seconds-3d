extends Node3D
## Title screen: the Night Market in the rain behind the menu. Continue / New game / Controls / Credits.
const CREDITS := "BORROWED SECONDS\n\nA game by RAHUL\n\n\nDirection, story and design\nRahul\n\n3D art\nClaude Duet\n\nCode\nClaude Code, Freebuff\n\nCharacter animations\nQuaternius, Universal Animation Library (CC0)\n\nFont\nChakra Petch, Cadson Demak (OFL)\n\nEngine\nGodot\n\n\nFor everyone who is late."
var menu: VBoxContainer
var first: Button
var cam: Camera3D
var t: float = 0.0
var ui: CanvasLayer

func _ready() -> void:
	get_tree().paused = false
	var level := (load("res://assets/models/hub/bs3d_level_hub.glb") as PackedScene).instantiate() as Node3D
	add_child(level)
	for n in level.get_children():
		if String(n.name).begins_with("light_"):
			var l := OmniLight3D.new()
			l.light_color = {"cyan": Color(0.0, 0.85, 1.0), "magenta": Color(1.0, 0.15, 0.7), "amber": Color(1.0, 0.6, 0.2)}.get(String(n.name).split("_")[1], Color(0.62, 0.3, 1.0))
			l.light_energy = 2.5
			l.omni_range = 11.0
			level.add_child(l)
			l.global_position = (n as Node3D).global_position
	var hero := (load("res://player/visual/player_visual.tscn") as PackedScene).instantiate() as PlayerVisual
	add_child(hero)
	hero.position = Vector3(1.9, 0, 6.2)
	hero.rotation.y = 2.75
	hero.play(&"Idle")
	cam = Camera3D.new()
	cam.fov = 50
	add_child(cam)
	cam.current = true
	_build_menu()

func _build_menu() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.01, 0.06, 0.45)
	shade.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	shade.offset_right = 560
	ui.add_child(shade)
	menu = VBoxContainer.new()
	menu.position = Vector2(70, 110)
	menu.add_theme_constant_override("separation", 12)
	ui.add_child(menu)
	var name_l := Label.new()
	name_l.text = "BORROWED\nSECONDS"
	name_l.add_theme_font_override("font", load("res://assets/fonts/ChakraPetch-Bold.ttf"))
	name_l.add_theme_font_size_override("font_size", 78)
	name_l.add_theme_constant_override("line_spacing", -18)
	name_l.add_theme_color_override("font_color", Color(0.92, 0.98, 1.0))
	name_l.add_theme_color_override("font_shadow_color", Color(1.0, 0.1, 0.6, 0.8))
	name_l.add_theme_constant_override("shadow_offset_x", 4)
	name_l.add_theme_constant_override("shadow_offset_y", 3)
	menu.add_child(name_l)
	var gap := Control.new()
	gap.custom_minimum_size.y = 16
	menu.add_child(gap)
	var started := Save.model.missions_cleared > 0 or Save.model.talked("hub_first_visit")
	if started:
		first = _button("CONTINUE   mission %d of %d" % [Campaign.number(Campaign.next_mission()), Campaign.ORDER.size()], _continue)
	var fresh := _button("NEW GAME", _new_game.bind(started))
	if first == null:
		first = fresh
	_button("CONTROLS", _controls)
	_button("CREDITS", _credits)
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		_button("QUIT", func() -> void: get_tree().quit())
	first.grab_focus()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _button(text: String, act: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(400, 54)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(act)
	menu.add_child(b)
	return b

func _continue() -> void:
	get_tree().change_scene_to_file(Campaign.TOWNS[Save.model.town if Campaign.TOWNS.has(Save.model.town) else "market"][1])

func _new_game(ask: bool) -> void:
	if not ask:
		_start_fresh()
		return
	var p := InfoPanel.open(self, "Start again from the beginning?\n\nYour old game will be replaced.", "Yes, start again")
	p.accepted.connect(_start_fresh)
	p.closed.connect(first.grab_focus)

func _start_fresh() -> void:
	Save.new_game()
	get_tree().change_scene_to_file(Campaign.TOWNS["market"][1])

func _controls() -> void:
	var touch: bool = (load("res://ui/touch/touch_controls.gd") as GDScript).wanted()
	InfoPanel.open(self, "LEFT THUMB: move.  RIGHT SIDE, drag: look.\nATTACK: tap for combos, hold for a heavy hit, swipe up to launch.\nDODGE just before a hit saves a second.\nBORROW slows the world. Past zero you are in debt.\nHEAL (hold) spends three seconds.\nButton size: pause menu, Touch controls." if touch else
		"WASD move,  mouse look,  Space jump (hold for higher)\nJ attack (hold = heavy),  K pistol,  Shift dodge\nE borrow time,  F heal (hold),  Q lock on,  R change weapon\nE talk in towns,  Esc pause").closed.connect(first.grab_focus)

func _credits() -> void:
	Credits.open(self).finished.connect(first.grab_focus)

func _process(delta: float) -> void:
	t += delta
	var a := sin(t * 0.07) * 0.10
	cam.look_at_from_position(Vector3(0.2 + a * 6.0, 1.75, 10.6), Vector3(0.0 + a * 10.0, 2.1, 0.0))
