class_name MissionBoard
extends CanvasLayer
## Mission board screen (Draft 3 H9). One card per mission that starts in this town; they open in story order.
signal closed
signal head_out(mission: int)
const HUB_TEXT: StoryData = preload("res://data/story/hub_story.tres")   # names: texts["mission_N"]
var town: String = "market"
var ids: Array = []
var panel: PanelContainer
var cards: Array[Button] = []
var head_btn: Button
var leave_btn: Button
var selected: int = -1

static func open(parent: Node, town_id: String = "market") -> MissionBoard:
	var b := MissionBoard.new()
	b.town = town_id
	parent.add_child(b)
	return b

static func fmt_time(sec: float) -> String:
	return "%d:%02d" % [int(sec) / 60, int(sec) % 60]

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().call_group("hud", "push_modal", self)
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(760, 480)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.09, 0.97)
	sb.border_color = Color(0.2, 0.9, 1.0)
	sb.set_border_width_all(3)
	sb.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var title := Label.new()
	title.text = "MISSION BOARD"
	title.add_theme_font_size_override("font_size", 30)
	v.add_child(title)
	var m: SaveModel = Save.model
	ids = Campaign.missions_of(town)
	for id in ids:
		var title_n: String = HUB_TEXT.texts["mission_" + id]
		var no := Campaign.number(id)
		var b := Button.new()
		b.custom_minimum_size = Vector2(720, 44)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 20)
		if not m.unlocked(id):
			b.text = "%d   ???        [LOCKED] clear mission %d first" % [no, no - 1]
			b.disabled = true
			b.modulate = Color(1, 1, 1, 0.42)
		else:
			var rank := m.best_rank_of(id)
			var time_s := m.best_time_of(id)
			b.text = "%d   %s        Best rank: %s    Best time: %s" % [
				no, title_n, rank if rank != "" else "-", fmt_time(time_s) if time_s > 0.0 else "-"]
			b.pressed.connect(select.bind(int(id)))
		cards.append(b)
		v.add_child(b)
	head_btn = Button.new()
	head_btn.text = "Head out"
	head_btn.disabled = true
	head_btn.custom_minimum_size = Vector2(260, 46)
	head_btn.add_theme_font_size_override("font_size", 22)
	head_btn.pressed.connect(_on_head_out)
	v.add_child(head_btn)
	leave_btn = Button.new()
	leave_btn.text = "Leave the board (Esc)"
	leave_btn.pressed.connect(close)
	v.add_child(leave_btn)
	for k in range(ids.size(), 0, -1):   # start on the newest open mission
		if not cards[k - 1].disabled:
			cards[k - 1].grab_focus()
			break
	(load("res://ui/touch/touch_controls.gd") as GDScript).fit(self)

func select(n: int) -> void:
	selected = n
	head_btn.disabled = false
	head_btn.grab_focus()

func _on_head_out() -> void:
	if selected < 1:
		return
	close()
	head_out.emit(selected)

func close() -> void:
	get_tree().call_group("hud", "pop_modal", self)
	closed.emit()
	queue_free()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
