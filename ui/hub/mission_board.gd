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
	var v := Ui.modal(self, panel, Ui.TIME, Vector2(780, 470), 7)
	v.add_child(Ui.label("MISSION BOARD", 36, Ui.PAPER, true))
	var m: SaveModel = Save.model
	ids = Campaign.missions_of(town)
	for id in ids:
		var title_n: String = HUB_TEXT.texts["mission_" + id]
		var no := Campaign.number(id)
		var b := TicketRow.make("???" if not m.unlocked(id) else title_n, "", "", 46)
		b.lead = "%02d" % no
		if not m.unlocked(id):
			b.disabled = true
			b.note = "AFTER %02d" % (no - 1)
			b.note_col = Ui.DIM
		else:
			var rank := m.best_rank_of(id)
			var time_s := m.best_time_of(id)
			b.note = "%s   %s" % [fmt_time(time_s), rank] if time_s > 0.0 else "NEW"
			b.note_col = Ui.BRASS if time_s > 0.0 else Ui.TIME
			b.pressed.connect(select.bind(int(id)))
		cards.append(b)
		v.add_child(b)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	head_btn = Button.new()
	head_btn.text = "Head out"
	head_btn.disabled = true
	head_btn.custom_minimum_size = Vector2(260, 48)
	head_btn.add_theme_font_override("font", Ui.TITLE)
	head_btn.add_theme_font_size_override("font_size", 24)
	head_btn.pressed.connect(_on_head_out)
	row.add_child(head_btn)
	leave_btn = Button.new()
	leave_btn.text = "Leave the board (Esc)"
	leave_btn.pressed.connect(close)
	row.add_child(leave_btn)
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
