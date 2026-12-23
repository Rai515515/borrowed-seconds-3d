class_name InfoPanel
extends CanvasLayer
## Simple hub message panel (Draft 3 H10): one line of text + Close. Pauses the world like the other hub screens.
signal closed
var message: String = ""
var panel: PanelContainer
var label: Label
var close_btn: Button
var action_text: String = ""        # set by open(): a second button that emits `accepted`
signal accepted

static func open(parent: Node, text: String, action: String = "") -> InfoPanel:
	var p := InfoPanel.new()
	p.message = text
	p.action_text = action
	parent.add_child(p)
	return p

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().call_group("hud", "push_modal", self)
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(640, 220)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.09, 0.97)
	sb.border_color = Color(1.0, 0.4, 0.55)
	sb.set_border_width_all(3)
	sb.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	label = Label.new()
	label.text = message
	label.add_theme_font_size_override("font_size", 24)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(590, 0)
	v.add_child(label)
	var go_btn: Button = null
	if action_text != "":
		go_btn = Button.new()
		go_btn.name = "Accept"
		go_btn.text = action_text
		go_btn.custom_minimum_size = Vector2(220, 44)
		go_btn.pressed.connect(func() -> void:
			close()
			accepted.emit())
		v.add_child(go_btn)
	close_btn = Button.new()
	close_btn.text = "Close (Esc)"
	close_btn.custom_minimum_size = Vector2(220, 44)
	close_btn.pressed.connect(close)
	v.add_child(close_btn)
	(go_btn if go_btn != null else close_btn).grab_focus()
	(load("res://ui/touch/touch_controls.gd") as GDScript).fit(self)

func close() -> void:
	get_tree().call_group("hud", "pop_modal", self)
	closed.emit()
	queue_free()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
