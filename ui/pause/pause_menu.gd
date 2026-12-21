class_name PauseMenu
extends CanvasLayer
## Esc / Start: pause, with what you own and the move list (locked moves greyed with their price).
var panel: PanelContainer

static func open(parent: Node) -> PauseMenu:
	var p := PauseMenu.new()
	parent.add_child(p)
	return p

func _line(box: VBoxContainer, text: String, dim: bool = false, size: int = 17) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	if dim:
		l.modulate = Color(1, 1, 1, 0.4)
	box.add_child(l)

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
	var v := VBoxContainer.new()
	panel.add_child(v)
	var m: SaveModel = Save.model
	_line(v, "PAUSED", false, 30)
	_line(v, "Chips: %d" % m.chips)
	for id in ShopData.ATTRIBUTES:
		_line(v, "%s   level %d/3" % [ShopData.ATTRIBUTES[id]["name"], m.level(id)])
	_line(v, "")
	_line(v, "J attack x4 · J J pause J rush · hold J heavy · K Tick · Shift dodge · Space jump")
	_line(v, "Lock (Q) + S + J launcher · Lock + W + J stinger · in the air Lock + S + J helm breaker")
	_line(v, "Hold E Overclock (slows enemies, burns Seconds) · hold F heal (3 Seconds)")
	_line(v, "")
	for id in ShopData.MOVES:
		var mv: Dictionary = ShopData.MOVES[id]
		var owned := m.owns(id)
		_line(v, "%s  [%s]  %s" % [mv["name"], mv["input"], "" if owned else "- %d chips at the shop" % mv["price"]], not owned)
	var resume := Button.new()
	resume.text = "Resume (Esc)"
	resume.pressed.connect(close)
	v.add_child(resume)
	var back := Button.new()
	back.text = "Return to the Night Market"
	back.pressed.connect(_return_to_hub)
	v.add_child(back)
	resume.grab_focus()
	(load("res://ui/touch/touch_controls.gd") as GDScript).fit(self)

func _return_to_hub() -> void:
	close()
	get_tree().root.set_meta("hub_spawn", "from_mission")
	get_tree().change_scene_to_file("res://levels/hub/hub.tscn")

func close() -> void:
	get_tree().call_group("hud", "pop_modal", self)
	get_tree().paused = false
	queue_free()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
