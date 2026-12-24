class_name Credits
extends CanvasLayer
## Rolling credits. Any key or tap ends them.
signal finished
var roll: VBoxContainer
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
	roll = VBoxContainer.new()
	roll.add_theme_constant_override("separation", 2)
	roll.set_anchors_preset(Control.PRESET_CENTER_TOP)
	roll.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(roll)
	roll.add_child(TitleMark.new())
	var words: String = (load("res://ui/title/title.gd") as GDScript).get_script_constant_map()["CREDITS"]
	for block in words.split("\n\n").slice(1):       # each block: what, then who
		var lines := block.strip_edges().split("\n")
		var gap := Control.new()
		gap.custom_minimum_size.y = 44
		roll.add_child(gap)
		for i in lines.size():
			var head := i == 0 and lines.size() > 1
			var l := Ui.label(lines[i], 18 if head else 32, Ui.BRASS if head else Ui.PAPER, true)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			roll.add_child(l)
	roll.offset_top = 720

func _process(delta: float) -> void:
	t += delta
	roll.offset_top = 720.0 - t * 62.0
	roll.offset_bottom = roll.offset_top + roll.get_combined_minimum_size().y
	if roll.offset_bottom < -20.0:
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
