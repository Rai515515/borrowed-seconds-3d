class_name EndingChoice
extends CanvasLayer
## The last choice at the Clock Tower. No Esc: one of the buttons has to be pressed. Text lives in the Mission 5 story file.
signal chosen(id: String)
var text: StoryData
var gift: bool = false
var buttons: Dictionary = {}

static func open(parent: Node, story: StoryData, with_gift: bool) -> EndingChoice:
	var e := EndingChoice.new()
	e.text = story
	e.gift = with_gift
	parent.add_child(e)
	return e

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	get_tree().call_group("hud", "push_modal", self)
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.01, 0.03, 0.82)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.add_theme_constant_override("separation", 16)
	add_child(v)
	var l := Label.new()
	l.text = StoryData.with_keys(text.texts["ending_ask_gift" if gift else "ending_ask"])
	l.add_theme_font_size_override("font_size", 28)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(760, 0)
	v.add_child(l)
	for id in (["pay", "break", "gift"] if gift else ["pay", "break"]):
		var words := String(text.texts["ending_" + id])
		var dot := words.find(". ")
		var b := TicketRow.make(words.left(dot), words.substr(dot + 2), "", 74)
		b.custom_minimum_size.x = 860
		b.pressed.connect(_pick.bind(id))
		buttons[id] = b
		v.add_child(b)
	(buttons["pay"] as Button).grab_focus()
	(load("res://ui/touch/touch_controls.gd") as GDScript).fit(self)

func _pick(id: String) -> void:
	get_tree().call_group("hud", "pop_modal", self)
	get_tree().paused = false
	chosen.emit(id)
	queue_free()
