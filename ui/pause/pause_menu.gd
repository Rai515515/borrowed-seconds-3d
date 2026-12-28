class_name PauseMenu
extends CanvasLayer
## Esc / Start: pause, with what you own and the move list (locked moves greyed with their price).
## BATCH 2 P1.2: "Touch controls" page with sliders (button size, opacity, stick radius, camera speed)
## and a Reset to default button. Changes apply at once.
const TS := preload("res://data/touch/touch_settings.gd")
const TouchRef := preload("res://ui/touch/touch_controls.gd")
const SLIDER_ROWS := [
	{"key": "button_scale", "label": "Button size", "step": 0.01, "fmt": "%.2fx"},
	{"key": "opacity", "label": "Button opacity", "step": 0.01, "fmt": "%.2f"},
	{"key": "stick_mm", "label": "Stick radius", "step": 0.5, "fmt": "%.1f mm"},
	{"key": "cam_sens", "label": "Camera speed", "step": 0.0001, "fmt": "%.4f"},
]
var panel: PanelContainer
var main_box: VBoxContainer
var touch_page: VBoxContainer
var sliders: Dictionary = {}
var value_labels: Dictionary = {}
var aim_toggle: Button
var compact_toggle: Button
var graphics_toggle: Button

static func open(parent: Node) -> PauseMenu:
	var p := PauseMenu.new()
	parent.add_child(p)
	return p

func _line(box: Control, text: String, dim: bool = false, size: int = 17) -> Label:
	var l := Label.new()
	l.text = text
	Ui.style(l, size, Ui.PAPER, size >= 30)
	if dim:
		l.modulate = Color(1, 1, 1, 0.5)
	box.add_child(l)
	return l

func _button(box: VBoxContainer, text: String, act: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 50
	Ui.style(b, 22, Ui.PAPER, true)
	b.remove_theme_color_override("font_color")
	b.pressed.connect(act)
	box.add_child(b)
	return b

## A key cap and what it does.
func _key(box: VBoxContainer, key: String, what: String, dim: bool = false) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	if dim:
		h.modulate.a = 0.5
	box.add_child(h)
	var k := Ui.label(key, 15, Ui.BRASS if not dim else Ui.DIM, true)
	var sb := TicketBox.make(TicketBox.Kind.SLANT, Color(Ui.INK2, 0.95), Color(Ui.BRASS, 0.5), Color.TRANSPARENT, Vector2(9, 3))
	sb.content_margin_right = 20
	k.add_theme_stylebox_override("normal", sb)
	k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(k)
	var w := Ui.label(what, 17)
	w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_child(w)

## What you bought for your body: name and three marks.
class Gauge extends Control:
	var words := ""
	var n := 0
	func _init() -> void:
		custom_minimum_size = Vector2(0, 22)
	func _draw() -> void:
		Ui.text(self, Ui.TEXT, Vector2(4, 17), words, 17, Ui.PAPER if n > 0 else Ui.DIM)
		for i in 3:
			var r := Rect2(size.x - 86 + i * 28, 5, 22, 12)
			if i < n:
				draw_colored_polygon(TicketBox.rounded_outline(r, 5.0), Ui.BRASS)
			else:
				var path := TicketBox.rounded_outline(r, 5.0)
				path.append(path[0])
				draw_polyline(path, Color(Ui.PAPER, 0.35), 1.5, true)

func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().call_group("hud", "push_modal", self)
	panel = PanelContainer.new()
	var root := Ui.modal(self, panel, Ui.TIME, Vector2(1060, 0), 0)
	(panel.get_theme_stylebox("panel") as TicketBox).content_margin_top = 24
	main_box = VBoxContainer.new()
	root.add_child(main_box)
	var m: SaveModel = Save.model
	var touch_ui: bool = TouchRef.wanted()
	var head := HBoxContainer.new()
	main_box.add_child(head)
	_line(head, "TIME OUT", false, 40).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_line(head, "%d CHIPS" % m.chips, false, 30).add_theme_color_override("font_color", Ui.BRASS)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 34)
	main_box.add_child(cols)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 400
	left.add_theme_constant_override("separation", 10)
	cols.add_child(left)
	var resume := _button(left, "Resume" if touch_ui else "Resume (Esc)", close)
	_button(left, "Touch controls" if touch_ui else "Controls & display", _open_touch_page)
	var in_town := get_tree().current_scene != null and "town_id" in get_tree().current_scene
	_button(left, "Save and go to the title" if in_town else "Walk out on the job", _return_to_hub)
	for v in [["MUSIC", "music_vol"], ["SOUND", "sound_vol"]]:
		var h := HBoxContainer.new()
		left.add_child(h)
		var l := Ui.label(v[0], 18, Ui.PAPER)
		l.custom_minimum_size.x = 96
		h.add_child(l)
		var sl := HSlider.new()
		sl.max_value = 10
		sl.step = 1
		sl.value = m.get(v[1])
		sl.custom_minimum_size = Vector2(0, 38)
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sl.value_changed.connect(func(x: float) -> void:
			m.set(v[1], x)
			Music.set_volumes(m.music_vol, m.sound_vol)
			Sfx.play(self, "tick"))
		h.add_child(sl)
	for id in ShopData.ATTRIBUTES:
		var g := Gauge.new()
		g.words = ShopData.ATTRIBUTES[id]["name"]
		g.n = m.level(id)
		left.add_child(g)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 5)
	cols.add_child(right)
	if touch_ui:   # BATCH 2 P1.5: touch hints instead of keyboard hints
		_line(right, "Left half: drag to move.  Right half: drag to look.")
		_line(right, "Hold GUN for energy stream." + (" MORE opens HEAL and LOCK." if TS.compact_controls else ""))
		_line(right, "Hold BORROW to slow time. BORROW + ATTACK = Clock Break.")
	else:
		for k in [["J x4", "Slash.  J J, wait, J = flurry.  Hold J = heavy"], ["K (hold)", "Energy stream"], ["Shift", "Dodge.  Just in time saves a second"], ["Q", "Lock on"],
				["Q + S + J", "Launch.  In the air: helm breaker"], ["Q + W + J", "Stinger"], ["E", "Hold to borrow time. E + hold J = Clock Break"], ["F", "Hold to heal, 3 seconds"]]:
			_key(right, k[0], k[1])
	for id in ShopData.MOVES:
		var mv: Dictionary = ShopData.MOVES[id]
		var owned := m.owns(id)
		var input_txt: String = String(mv.get("touch_input", mv["input"])) if touch_ui else String(mv["input"])
		_key(right, input_txt, String(mv["name"]) + ("" if owned else "   (%d chips)" % mv["price"]), not owned)
	resume.grab_focus()
	(load("res://ui/touch/touch_controls.gd") as GDScript).fit(self)

# ---------- Touch controls page (P1.2) ----------
func _open_touch_page() -> void:
	if touch_page == null:
		_build_touch_page(main_box.get_parent())
	main_box.visible = false
	touch_page.visible = true
	if sliders.has("button_scale"):
		(sliders["button_scale"] as HSlider).grab_focus()

func _close_touch_page() -> void:
	if touch_page != null:
		touch_page.visible = false
	main_box.visible = true
	var b: Button = null
	for c in main_box.find_children("*", "Button", true, false):
		if c is Button and (c as Button).text.begins_with("Resume"):
			b = c
	if b != null:
		b.grab_focus()

func _build_touch_page(root: VBoxContainer) -> void:
	touch_page = VBoxContainer.new()
	root.add_child(touch_page)
	_line(touch_page, "TOUCH CONTROLS", false, 30)
	_line(touch_page, "Drag a slider. Compact hides extra controls under MORE.", true, 15)
	var toggles := HBoxContainer.new()
	toggles.add_theme_constant_override("separation", 10)
	touch_page.add_child(toggles)
	aim_toggle = Button.new()
	aim_toggle.text = "Aim assist: %s" % ("On" if TS.aim_assist else "Off")
	aim_toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aim_toggle.pressed.connect(func() -> void:
		TS.aim_assist = not TS.aim_assist
		_update_control_labels())
	toggles.add_child(aim_toggle)
	compact_toggle = Button.new()
	compact_toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	compact_toggle.pressed.connect(func() -> void:
		TS.compact_controls = not TS.compact_controls
		_update_control_labels()
		_apply_touch_live())
	toggles.add_child(compact_toggle)
	# The graphics helper is provided by the performance workstream, when present.
	var quality_path := "res://core/graphics_quality.gd"
	if ResourceLoader.exists(quality_path):
		var quality: GDScript = load(quality_path)
		graphics_toggle = Button.new()
		graphics_toggle.text = "Graphics: " + String(quality.label())
		graphics_toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		graphics_toggle.pressed.connect(func() -> void:
			quality.cycle()
			graphics_toggle.text = "Graphics: " + String(quality.label()))
		toggles.add_child(graphics_toggle)
	_update_control_labels()
	for row in SLIDER_ROWS:
		var key: String = row["key"]
		var lim: Array = TS.LIMITS[key]
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		touch_page.add_child(h)
		var name_l := Label.new()
		name_l.text = row["label"]
		name_l.custom_minimum_size = Vector2(180, 0)
		name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(name_l)
		var sl := HSlider.new()
		sl.min_value = float(lim[0])
		sl.max_value = float(lim[1])
		sl.step = float(row["step"])
		sl.value = TS.get_value(key)
		sl.custom_minimum_size = Vector2(280, 44)
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(sl)
		var val_l := Label.new()
		val_l.custom_minimum_size = Vector2(90, 0)
		val_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		val_l.text = String(row["fmt"]) % sl.value
		h.add_child(val_l)
		sl.value_changed.connect(_on_slider.bind(key, val_l, String(row["fmt"])))
		sliders[key] = sl
		value_labels[key] = val_l
	var reset := Button.new()
	reset.text = "Reset to default"
	reset.pressed.connect(_reset_touch)
	touch_page.add_child(reset)
	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(_close_touch_page)
	touch_page.add_child(back)
	(load("res://ui/touch/touch_controls.gd") as GDScript).fit(touch_page)

func _update_control_labels() -> void:
	if aim_toggle != null:
		aim_toggle.text = "Aim assist: %s" % ("On" if TS.aim_assist else "Off")
	if compact_toggle != null:
		compact_toggle.text = "Layout: %s" % ("Compact" if TS.compact_controls else "Full")

func _on_slider(v: float, key: String, val_l: Label, fmt: String) -> void:
	var c := TS.set_value(key, v)
	val_l.text = fmt % c
	_apply_touch_live()

func _reset_touch() -> void:
	TS.reset()
	_update_control_labels()
	for key in sliders:
		var sl: HSlider = sliders[key]
		sl.set_value_no_signal(TS.get_value(key))
		for row in SLIDER_ROWS:
			if row["key"] == key:
				(value_labels[key] as Label).text = String(row["fmt"]) % TS.get_value(key)
	_apply_touch_live()

func _apply_touch_live() -> void:
	for n in get_tree().get_nodes_in_group("touch_controls"):
		if n.has_method("relayout"):
			n.relayout()
		if n.has_method("queue_redraw"):
			var c := n.get("canvas") as Control
			if c != null:
				c.queue_redraw()

func _return_to_hub() -> void:
	close()
	get_tree().root.set_meta("hub_spawn", "from_mission")
	var here := get_tree().current_scene
	if here != null and "town_id" in here:
		Save.write()
		Wipe.go(here, "res://ui/title/title.tscn")
		return
	var mc := here.get_node_or_null("MissionController") if here != null else null
	Wipe.go(here, Campaign.TOWNS[mc._home() if mc != null else "market"][1])

func close() -> void:
	Save.model.touch = TS.to_dict()
	Save.write()
	get_tree().call_group("hud", "pop_modal", self)
	get_tree().paused = false
	queue_free()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
