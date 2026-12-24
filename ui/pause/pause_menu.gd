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

static func open(parent: Node) -> PauseMenu:
	var p := PauseMenu.new()
	parent.add_child(p)
	return p

func _line(box: VBoxContainer, text: String, dim: bool = false, size: int = 17) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	if dim:
		l.modulate = Color(1, 1, 1, 0.4)
	box.add_child(l)
	return l

func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().call_group("hud", "push_modal", self)
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.1, 0.95)
	sb.border_color = Color(0.1, 0.9, 1.0)
	sb.set_border_width_all(3)
	sb.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	var root := VBoxContainer.new()
	panel.add_child(root)
	main_box = VBoxContainer.new()
	root.add_child(main_box)
	var m: SaveModel = Save.model
	_line(main_box, "PAUSED", false, 30)
	_line(main_box, "Chips: %d" % m.chips)
	var levels: Array[String] = []        # four to a line: one each made the last button leave the screen
	for id in ShopData.ATTRIBUTES:
		levels.append("%s %d/3" % [ShopData.ATTRIBUTES[id]["name"], m.level(id)])
	for i in range(0, levels.size(), 4):
		_line(main_box, " · ".join(levels.slice(i, i + 4)))
	_line(main_box, "")
	var touch_ui: bool = TouchRef.wanted()
	if touch_ui:   # BATCH 2 P1.5: touch hints instead of keyboard hints
		_line(main_box, "Left half: drag to move · Right half: drag to look")
		_line(main_box, "Right side: ATTACK · DODGE · JUMP · Pause button top-right")
		_line(main_box, "GUN fires · LOCK locks on · hold BORROW to slow time · hold HEAL to heal")
	else:
		_line(main_box, "J attack x4 · J J pause J rush · hold J heavy · K Tick · Shift dodge · Space jump")
		_line(main_box, "Lock (Q) + S + J launcher · Lock + W + J stinger · in the air Lock + S + J helm breaker")
		_line(main_box, "Hold E Overclock (slows enemies, burns Seconds) · hold F heal (3 Seconds)")
	_line(main_box, "")
	for id in ShopData.MOVES:
		var mv: Dictionary = ShopData.MOVES[id]
		var owned := m.owns(id)
		var input_txt: String = String(mv.get("touch_input", mv["input"])) if touch_ui else String(mv["input"])
		_line(main_box, "%s  [%s]  %s" % [mv["name"], input_txt, "" if owned else "- %d chips at the shop" % mv["price"]], not owned)
	var resume := Button.new()
	resume.text = "Resume" if touch_ui else "Resume (Esc)"
	resume.pressed.connect(close)
	main_box.add_child(resume)
	var touch_btn := Button.new()
	touch_btn.text = "Touch controls"
	touch_btn.pressed.connect(_open_touch_page)
	main_box.add_child(touch_btn)
	var back := Button.new()
	var in_town := get_tree().current_scene != null and "town_id" in get_tree().current_scene
	back.text = "Save and go to the title screen" if in_town else "Leave the mission"
	back.pressed.connect(_return_to_hub)
	main_box.add_child(back)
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
	var b := main_box.get_child(0) as Button
	for c in main_box.get_children():
		if c is Button and (c as Button).text.begins_with("Resume"):
			b = c
	if b != null:
		b.grab_focus()

func _build_touch_page(root: VBoxContainer) -> void:
	touch_page = VBoxContainer.new()
	root.add_child(touch_page)
	_line(touch_page, "TOUCH CONTROLS", false, 30)
	_line(touch_page, "Drag a slider. Changes apply at once.", true, 15)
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

func _on_slider(v: float, key: String, val_l: Label, fmt: String) -> void:
	var c := TS.set_value(key, v)
	val_l.text = fmt % c
	_apply_touch_live()

func _reset_touch() -> void:
	TS.reset()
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
		get_tree().change_scene_to_file("res://ui/title/title.tscn")
		return
	var mc := here.get_node_or_null("MissionController") if here != null else null
	get_tree().change_scene_to_file(Campaign.TOWNS[mc._home() if mc != null else "market"][1])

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
