class_name Credits
extends CanvasLayer
## Rolling credits. Any key or tap ends them.
signal finished
var label: Label
var t: float = 0.0

static func open(parent: Node) -> Credits:
	var c := Credits.new()
	parent.add_child(c)
	return c

func _ready() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.01, 0.04, 0.96)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	label = Label.new()
	label.text = (load("res://ui/title/title.gd") as GDScript).get_script_constant_map()["CREDITS"]
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 24)
	label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(label)
	label.position.y = 720

func _process(delta: float) -> void:
	t += delta
	label.offset_top = 720.0 - t * 62.0
	label.offset_bottom = label.offset_top + label.get_combined_minimum_size().y
	if label.offset_bottom < -20.0:
		_end()

func _input(event: InputEvent) -> void:
	if t > 0.5 and event.is_released() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventJoypadButton):
		get_viewport().set_input_as_handled()
		_end()

func _end() -> void:
	if is_queued_for_deletion():
		return
	finished.emit()
	queue_free()
