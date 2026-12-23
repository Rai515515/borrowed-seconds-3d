class_name HubUi
extends CanvasLayer
## Hub-only UI (Draft 3): the current objective line and a bottom subtitle line. No combat HUD here.
var objective: Label
var sub_panel: PanelContainer
var sub_name: Label
var sub_text: Label
var _lines: Array = []          # queued [speaker, text] lines for the typewriter
var _line_t: float = 0.0
const CHARS_PER_S := 40.0

func _ready() -> void:
	layer = 10
	(load("res://ui/fps_counter.gd") as GDScript).attach(self)
	objective = Label.new()
	objective.add_theme_font_size_override("font_size", 20)
	objective.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	objective.add_theme_constant_override("outline_size", 6)
	objective.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	objective.position = Vector2(20, 16)
	objective.visible = false
	add_child(objective)
	sub_panel = PanelContainer.new()
	sub_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	sub_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sub_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sub_panel.offset_left = -360
	sub_panel.offset_right = 360
	sub_panel.offset_top = -120
	sub_panel.offset_bottom = -40
	sub_panel.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.08, 0.82)
	sb.border_color = Color(0.1, 0.9, 1.0, 0.7)
	sb.border_width_left = 4
	sb.set_content_margin_all(12)
	sub_panel.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	sub_panel.add_child(v)
	sub_name = Label.new()
	sub_name.add_theme_font_size_override("font_size", 14)
	sub_name.add_theme_color_override("font_color", Color(0.3, 0.95, 1.0))
	v.add_child(sub_name)
	sub_text = Label.new()
	sub_text.add_theme_font_size_override("font_size", 20)
	sub_text.custom_minimum_size = Vector2(690, 0)
	sub_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sub_text)
	add_child(sub_panel)
	StoryData.place_subtitle(sub_panel, sub_text)

func set_objective(text: String) -> void:
	objective.text = text
	objective.visible = text != ""

## Queue subtitle lines ([speaker, text]): they type out one at a time and never block movement.
func say(lines: Array) -> void:
	for l in lines:
		_lines.append(l)
	while _lines.size() > 4:   # never let old talk pile up
		_lines.remove_at(0)

## Somebody is talking to you right now: whatever was being said gives way.
func say_now(lines: Array) -> void:
	_lines.clear()
	_line_t = 0.0
	say(lines)

func _process(delta: float) -> void:
	if _lines.is_empty():
		sub_panel.visible = false
		return
	var line: Array = _lines[0]
	sub_name.text = String(line[0])
	sub_text.text = StoryData.with_keys(String(line[1]))
	_line_t += delta
	sub_text.visible_characters = int(_line_t * CHARS_PER_S)
	if _line_t > String(line[1]).length() / CHARS_PER_S + 1.8:
		_lines.pop_front()
		_line_t = 0.0
	sub_panel.visible = true
