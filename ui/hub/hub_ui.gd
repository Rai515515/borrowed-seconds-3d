class_name HubUi
extends CanvasLayer
## Hub-only UI (Draft 3): the current objective line and a bottom subtitle line. No combat HUD here.
var objective: Label
var ledger: Label
var sub_panel: PanelContainer
var sub_name: Label
var sub_text: Label
var photo: SpeakerPhoto
var _lines: Array = []          # queued [speaker, text] lines for the typewriter
var _line_t: float = 0.0
const CHARS_PER_S := 40.0

func _ready() -> void:
	add_to_group("hub_ui")
	layer = 10
	(load("res://ui/fps_counter.gd") as GDScript).attach(self)
	objective = Ui.label("", 20, Ui.BRASS)
	Ui.plate(objective, Ui.BRASS)
	objective.position = Vector2(20, 16)
	objective.visible = false
	add_child(objective)
	ledger = Ui.label("", 17, Ui.BRASS, true)
	Ui.plate(ledger, Ui.BRASS)
	ledger.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	ledger.offset_right = -20
	ledger.offset_top = 16
	ledger.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ledger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ledger)
	sub_panel = PanelContainer.new()
	sub_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	sub_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sub_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sub_panel.offset_left = -360
	sub_panel.offset_right = 360
	sub_panel.offset_top = -120
	sub_panel.offset_bottom = -40
	sub_panel.visible = false
	sub_panel.add_theme_stylebox_override("panel", Ui.slip())
	var parts := Ui.speech(sub_panel)
	photo = parts[0]
	sub_name = parts[1]
	sub_text = parts[2]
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
	var tc := get_tree().get_first_node_in_group("touch_controls")
	if sub_panel.anchor_top != 0.0 and tc != null and bool(tc.get("touch_mode")):
		StoryData.place_subtitle(sub_panel, sub_text)
	ledger.text = "CHIPS  %d" % Save.model.chips
	if _lines.is_empty():
		sub_panel.visible = false
		return
	var line: Array = _lines[0]
	if sub_name.text != String(line[0]):
		sub_name.text = String(line[0])
		sub_name.add_theme_color_override("font_color", Ui.voice(sub_name.text))
		(sub_panel.get_theme_stylebox("panel") as TicketBox).accent = Ui.voice(sub_name.text)
	sub_text.text = StoryData.with_keys(String(line[1]))
	_line_t += delta
	photo.show_who(sub_name.text)
	photo.talking = sub_text.visible_ratio < 1.0
	sub_text.visible_characters = int(_line_t * CHARS_PER_S)
	if _line_t > String(line[1]).length() / CHARS_PER_S + 1.8:
		_lines.pop_front()
		_line_t = 0.0
	sub_panel.visible = true
