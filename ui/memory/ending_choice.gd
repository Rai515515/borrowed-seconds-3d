class_name RootConsole
extends CanvasLayer
## The console under the great clock: two protocols, one of them is yours. No Esc; the old one only gets a "no".
signal restored
var buttons: Dictionary = {}
var _head: Label
var _list: VBoxContainer

static func open(parent: Node) -> RootConsole:
	var e := RootConsole.new()
	parent.add_child(e)
	return e

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	get_tree().call_group("hud", "push_modal", self)
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.01, 0.03, 0.86)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.add_theme_constant_override("separation", 18)
	add_child(v)
	_head = Ui.label("", 28, Ui.TIME, true)
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_head.custom_minimum_size = Vector2(820, 0)
	v.add_child(_head)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 14)
	v.add_child(_list)
	_step("ROOT CONTROL\nThe key turns. Five archives light up, one after another.", [
		["debt", "DEBT PROTOCOL", "Active. Loans, interest, automatic collection."],
		["dial", "ORIGINAL VOLUNTARY TRANSFER PROTOCOL", "Locked. Time can be given, and only given."]])

func _step(head: String, rows: Array) -> void:
	_head.text = head
	buttons.clear()
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for r in rows:
		var b := TicketRow.make(r[1], r[2], "", 78)
		b.custom_minimum_size.x = 860
		b.pressed.connect(_pick.bind(r[0]))
		buttons[r[0]] = b
		_list.add_child(b)
	(buttons[rows[-1][0]] as Button).grab_focus()
	(load("res://ui/touch/touch_controls.gd") as GDScript).fit(self)

func _pick(id: String) -> void:
	match id:
		"debt":
			_head.text = "No. Not one more night of it."
		"dial":
			Sfx.play(self, "stamp")
			_step("CREATOR IDENTIFIED. CONFIRM RESTORATION?\nMara and Orin are watching.", [["yes", "NO MORE LENDING", "Put your wrist on the console."]])
		"yes":
			Sfx.play(self, "roar")
			get_tree().call_group("hud", "pop_modal", self)
			get_tree().paused = false
			restored.emit()
			queue_free()
