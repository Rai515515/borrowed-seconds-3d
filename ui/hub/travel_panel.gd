class_name TravelPanel
extends CanvasLayer
## Pip's map: one button per town.
signal closed
signal picked(town: String)
var buttons: Dictionary = {}

static func open(parent: Node, here: String) -> TravelPanel:
	var p := TravelPanel.new()
	p.set_meta("here", here)
	parent.add_child(p)
	return p

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().call_group("hud", "push_modal", self)
	var v := Ui.modal(self, PanelContainer.new(), Ui.VOICE["PIP"], Vector2(640, 300), 10)
	v.add_child(Ui.label("PIP / TRANSIT", 16, Ui.VOICE["PIP"], true))
	v.add_child(Ui.label("WHERE TO?", 36, Ui.PAPER, true))
	var next_town := Campaign.town_of(Campaign.next_mission())
	var first: Button = null
	for id in Campaign.TOWN_ORDER:
		var nm: String = Campaign.TOWNS[id][0]
		var open_now := Campaign.town_open(id)
		var b := TicketRow.make(nm if open_now else "???", "", "", 54)
		if id == get_meta("here"):
			b.note = "YOU ARE HERE"
			b.disabled = true
		elif not open_now:
			b.note = "ROAD CLOSED"
			b.disabled = true
		else:
			b.note = "NEXT JOB" if id == next_town and Save.model.ending == "" else ""
			b.pressed.connect(func() -> void:
				close()
				picked.emit(id))
			if first == null or id == next_town:
				first = b
		buttons[id] = b
		v.add_child(b)
	var stay := Button.new()
	stay.text = "Stay (Esc)"
	stay.custom_minimum_size = Vector2(220, 44)
	stay.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	stay.pressed.connect(close)
	v.add_child(stay)
	(first if first != null else stay).grab_focus()
	(load("res://ui/touch/touch_controls.gd") as GDScript).fit(self)

func close() -> void:
	get_tree().call_group("hud", "pop_modal", self)
	closed.emit()
	queue_free()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
