extends Node3D
## Title screen: the Night Market in the rain behind the menu. Continue / New game / Controls / Credits.
const CREDITS := "BORROWED SECONDS\n\nA game by RAHUL\n\n\nDirection, story and design\nRahul\n\n3D art\nClaude Duet\n\nCode\nClaude Code, Freebuff\n\nCharacter animations\nQuaternius, Universal Animation Library (CC0)\n\nTypeface\nOxanium (The Oxanium Project Authors, SIL OFL)\nSpace Grotesk (The Space Grotesk Project Authors, SIL OFL)\n\nEngine\nGodot\n\n\nFor everyone who is late."
var menu: VBoxContainer
var first: Button
var cam: Camera3D
var t: float = 0.0
var ui: CanvasLayer

func _ready() -> void:
	get_tree().paused = false
	Music.play("title")
	Ambience.enter("title")
	var level := (load("res://assets/models/hub/bs3d_level_hub.glb") as PackedScene).instantiate() as Node3D
	add_child(level)
	preload("res://levels/hub/market_materials.gd").grade_signs(level)
	for n in level.get_children():
		if String(n.name).begins_with("light_"):
			var l := OmniLight3D.new()
			l.light_color = {"cyan": Color(0.0, 0.85, 1.0), "magenta": Color(1.0, 0.15, 0.7), "amber": Color(1.0, 0.6, 0.2)}.get(String(n.name).split("_")[1], Color(0.62, 0.3, 1.0))
			l.light_energy = 1.3
			l.omni_range = 8.0
			level.add_child(l)
			l.global_position = (n as Node3D).global_position
	var hero := (load("res://player/visual/player_visual.tscn") as PackedScene).instantiate() as PlayerVisual
	add_child(hero)
	hero.position = Vector3(1.9, 0, 6.2)
	hero.rotation.y = 2.75
	hero.play(&"Idle")
	# A soft, tightly bounded stall bounce reveals eyes and face without raising the whole city.
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.99, 0.85, 0.70)
	fill.light_energy = 0.78
	fill.omni_range = 2.55
	fill.position = Vector3(2.35, 2.00, 7.38)
	add_child(fill)
	cam = Camera3D.new()
	cam.fov = 50
	add_child(cam)
	cam.current = true
	_build_menu()
	GraphicsQuality.configure_world(self)

func _build_menu() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var shade := Control.new()          # the dark side of the picture, cut at one o'clock
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.draw.connect(func() -> void:
		var h := shade.size.y
		var card := Rect2(32, 34, 638, maxf(64.0, h - 68.0))
		shade.draw_colored_polygon(TicketBox.rounded_outline(card.grow(8), 36), Color(0, 0, 0, 0.28))
		var edge := TicketBox.rounded_outline(card, 30)
		shade.draw_colored_polygon(edge, Color(Ui.INK, 0.84))
		edge.append(edge[0])
		shade.draw_polyline(edge, Color(Ui.BRASS, 0.45), 1.5, true)
		shade.draw_line(Vector2(65, 51), Vector2(144, 51), Color(Ui.TIME, 0.75), 2.0, true)
		# Quiet ledger rules contained inside the softened frame.
		for i in 7:
			var y := 120.0 + i * 70.0
			if y < card.end.y - 30.0:
				shade.draw_line(Vector2(60, y), Vector2(card.end.x - 30, y), Color(Ui.BRASS, 0.055), 1.0)
		Ui.ledger_frame(shade, Ui.BRASS))
	ui.add_child(shade)
	menu = VBoxContainer.new()
	menu.position = Vector2(64, 68)
	menu.add_theme_constant_override("separation", 9)
	ui.add_child(menu)
	var network := Ui.label("CLOCK TOWER / CIVIL TIME NETWORK", 17, Ui.TIME, true)
	menu.add_child(network)
	menu.add_child(TitleMark.new())
	var tagline := Ui.label("EVERY SECOND HAS A PRICE", 19, Ui.BRASS, true)
	menu.add_child(tagline)
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	menu.add_child(gap)
	var started := Save.model.missions_cleared > 0 or Save.model.talked("hub_first_visit")
	if started:
		first = _button("CLOCK BACK IN", _continue, "continue, job %d of %d" % [Campaign.number(Campaign.next_mission()), Campaign.ORDER.size()])
	var fresh := _button("TAKE A LOAN", _new_game.bind(started), "new game")
	if first == null:
		first = fresh
	_button("HOW IT WORKS", _controls, "controls")
	_button("SIGNED BY", _credits, "credits")
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		_button("CLOCK OUT", func() -> void: Music.quit_game(get_tree()), "quit")
	var footer := Ui.label("NIGHT MARKET   |   CITY RECORD", 15, Ui.DIM, true)
	footer.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	footer.offset_left = 64
	footer.offset_bottom = -18
	footer.grow_vertical = Control.GROW_DIRECTION_BEGIN
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(footer)
	first.grab_focus()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _button(text: String, act: Callable, plain: String) -> Button:
	var b := TicketRow.make(text, "", plain, 54)
	b.custom_minimum_size.x = 540
	b.small_note = true
	b.note_col = Ui.PAPER.lerp(Ui.BRASS, 0.35)
	b.pressed.connect(act)
	menu.add_child(b)
	# Title navigation must be immediately legible even on a low-FPS phone.
	b.settle()
	return b

func _continue() -> void:
	Wipe.go(self, Campaign.TOWNS[Save.model.town if Campaign.TOWNS.has(Save.model.town) else "market"][1])

func _new_game(ask: bool) -> void:
	if not ask:
		_start_fresh()
		return
	var p := InfoPanel.open(self, "Start again from the beginning?\n\nYour old game will be replaced.", "Yes, start again")
	p.accepted.connect(_start_fresh)
	p.closed.connect(first.grab_focus)

func _start_fresh() -> void:
	Save.new_game()
	Wipe.go(self, Campaign.TOWNS["market"][1])

static func control_help(touch: bool) -> String:
	if touch:
		return "LEFT: drag to move. RIGHT: drag to look.\nATTACK: tap for combos; hold for heavy.\nHold GUN for the Tick energy beam.\nHold BORROW + ATTACK for a time special.\nDODGE just before a hit saves a second.\nMORE: lock, heal (hold), weapon switch.\nPause: aim assist, display, touch layout."
	return "WASD move | Mouse look | Space jump\nJ tap: sword combo; hold: heavy | K hold: Tick beam\nShift dodge | Q lock | R switch weapon\nQ + W + J: stinger | Q + S + J: launch\nHold E to borrow; E + hold J: time special\nHold F to heal | E in town: talk | Esc pause\nPause: aim assist and graphics quality."

func _controls() -> void:
	var touch: bool = (load("res://ui/touch/touch_controls.gd") as GDScript).wanted()
	InfoPanel.open(self, control_help(touch)).closed.connect(first.grab_focus)

func _credits() -> void:
	Credits.open(self).finished.connect(first.grab_focus)

func _process(delta: float) -> void:
	t += delta
	var a := sin(t * 0.07) * 0.10
	cam.look_at_from_position(Vector3(0.2 + a * 6.0, 1.75, 10.6), Vector3(0.0 + a * 10.0, 2.1, 0.0))
