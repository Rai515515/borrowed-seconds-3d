class_name TravelPanel
extends CanvasLayer
## Pip's map: one button per town.
signal closed
signal picked(town: String)
var buttons: Dictionary = {}

static func open(parent: Node, here: String) -> TravelPanel:
	var p := TravelPanel.new()
	p.set_meta("here", here)
	parent.add_child(p)
	return p

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().call_group("hud", "push_modal", self)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(620, 300)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.09, 0.97)
	sb.border_color = Color(0.7, 1.0, 0.25)
	sb.set_border_width_all(3)
	sb.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var t := Label.new()
	t.text = "WHERE TO?"
	t.add_theme_font_size_override("font_size", 30)
	v.add_child(t)
	var next_town := Campaign.town_of(Campaign.next_mission())
	var first: Button = null
	for id in Campaign.TOWN_ORDER:
		var b := Button.new()
		b.custom_minimum_size = Vector2(570, 54)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 22)
		var nm: String = Campaign.TOWNS[id][0]
		if id == get_meta("here"):
			b.text = nm + "   (you are here)"
			b.disabled = true
		elif not Campaign.town_open(id):
			b.text = "???   the road is not open yet"
			b.disabled = true
		else:
			b.text = nm + ("   <  next mission" if id == next_town and Save.model.ending == "" else "")
			b.pressed.connect(func() -> void:
				close()
				picked.emit(id))
			if first == null or id == next_town:
				first = b
		buttons[id] = b
		v.add_child(b)
	var stay := Button.new()
	stay.text = "Stay (Esc)"
	stay.custom_minimum_size = Vector2(220, 44)
	stay.pressed.connect(close)
	v.add_child(stay)
	(first if first != null else stay).grab_focus()
	(load("res://ui/touch/touch_controls.gd") as GDScript).fit(self)

func close() -> void:
	get_tree().call_group("hud", "pop_modal", self)
	closed.emit()
	queue_free()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
