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
	var v := Ui.modal(self, panel, Ui.DEBT, Vector2(680, 200), 14)
	v.add_child(Ui.label("CITY / NOTICE", 16, Ui.BRASS, true))
	label = Label.new()
	label.text = message
	label.add_theme_font_size_override("font_size", 22)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(590, 0)
	v.add_child(label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	var go_btn: Button = null
	if action_text != "":
		go_btn = Button.new()
		go_btn.name = "Accept"
		go_btn.text = action_text
		go_btn.custom_minimum_size = Vector2(220, 44)
		go_btn.pressed.connect(func() -> void:
			close()
			accepted.emit())
		row.add_child(go_btn)
	close_btn = Button.new()
	close_btn.text = "Close (Esc)"
	close_btn.custom_minimum_size = Vector2(220, 44)
	close_btn.pressed.connect(close)
	row.add_child(close_btn)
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
