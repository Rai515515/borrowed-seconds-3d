class_name Shop
extends CanvasLayer
## "Pawn & Seconds". Three tabs; keyboard (arrows / WASD, Enter, Esc) or pad (stick, A, Start).
signal closed
const TABS := ["Body", "Tricks", "Pockets"]
var tab: int = 0
var store: String = "pawn"
var tab_buttons: Array[Button] = []
var list: VBoxContainer
var chips_label: Label
var panel: PanelContainer

static func open(parent: Node, which: String = "pawn") -> Shop:
	var s := Shop.new()
	s.store = which
	parent.add_child(s)
	return s

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().call_group("hud", "push_modal", self)
	panel = PanelContainer.new()
	var v := Ui.modal(self, panel, Ui.BRASS, Vector2(780, 500))
	var head := HBoxContainer.new()
	v.add_child(head)
	var title := Ui.label(ShopData.STORES[store]["name"], 36, Ui.PAPER, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	chips_label = Ui.label("", 24, Ui.BRASS, true)
	head.add_child(chips_label)
	var tabs := HBoxContainer.new()
	v.add_child(tabs)
	tabs.visible = _tabbed()
	for i in TABS.size():
		var b := Button.new()
		b.text = TABS[i].to_upper()
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(230, 36)
		b.pressed.connect(show_tab.bind(i))
		tabs.add_child(b)
		tab_buttons.append(b)
	list = VBoxContainer.new()
	list.custom_minimum_size = Vector2(700, 310)
	list.add_theme_constant_override("separation", 6)
	v.add_child(list)
	var leave := Button.new()
	leave.name = "Leave"
	leave.text = "Leave the shop (Esc)"
	leave.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	leave.pressed.connect(close)
	v.add_child(leave)
	show_tab(0)
	(tab_buttons[0] if _tabbed() else list.get_child(0) as Button).grab_focus()
	(load("res://ui/touch/touch_controls.gd") as GDScript).fit(self)

func _tabbed() -> bool:
	return ShopData.STORES[store].get("tabs", false)

func ids_in(t: int) -> Array:
	if not _tabbed():
		return ShopData.STORES[store]["items"]
	return [ShopData.PAWN_ATTRIBUTES, ShopData.MOVES.keys(), ShopData.PAWN_ITEMS][t]

func row_for(id: String) -> TicketRow:
	var m: SaveModel = Save.model
	var price := m.price(id)
	var note := str(price) if price >= 0 else ""
	var pips := Vector2i.ZERO
	var entry: Dictionary
	if ShopData.ATTRIBUTES.has(id):
		entry = ShopData.ATTRIBUTES[id]
		pips = Vector2i(m.level(id), 3)
		if price < 0:
			note = "FULL"
	elif ShopData.MOVES.has(id):
		entry = ShopData.MOVES[id]
		if price < 0:
			note = "YOURS"
	elif ShopData.COATS.has(id):
		entry = ShopData.COATS[id]
		if price < 0:
			note = "WEARING" if m.coat == id else "PUT ON"
	else:
		entry = ShopData.CONSUMABLES[id]
		if price < 0:
			note = "CARRYING"
	var touch: bool = (load("res://ui/touch/touch_controls.gd") as GDScript).wanted()
	var how: String = entry.get("touch_input" if touch else "input", "")
	var r := TicketRow.make(entry["name"], entry["effect"] + ("   [%s]" % how if how != "" else ""), note, 56)
	r.chip = price >= 0
	r.pips = pips
	r.icon_tex = Ui.picture(id)
	if price < 0:
		r.note_col = Ui.LIFE
	elif price > m.chips:
		r.note_col = Ui.DEBT
	return r

func show_tab(t: int) -> void:
	tab = t
	for i in tab_buttons.size():
		tab_buttons[i].set_pressed_no_signal(i == t)
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	for id in ids_in(t):
		var b := row_for(id)
		b.set_meta("id", id)
		var p: int = Save.model.price(id)
		b.modulate = Color(1, 1, 1, 1.0 if p < 0 or p <= Save.model.chips else 0.82)
		b.pressed.connect(purchase.bind(id))
		list.add_child(b)
	chips_label.text = "%d CHIPS" % Save.model.chips
	(load("res://ui/touch/touch_controls.gd") as GDScript).fit(self)

func purchase(id: String) -> void:
	var idx := ids_in(tab).find(id)
	var had: bool = Save.model.owns(id)
	var before: int = Save.model.chips
	if ShopData.COATS.has(id) and (had or Save.buy(id)):
		Save.model.coat = "" if Save.model.coat == id else id
		Save.write()
		get_tree().call_group("player", "wear_coat")
		Sfx.play(self, "buy")
	elif Save.buy(id):
		Sfx.play(self, "buy")
	else:
		Sfx.play(self, "nope")
	show_tab(tab)
	var row := list.get_child(idx) as Button
	for r in list.get_children():
		(r as TicketRow).settle()        # the list is only dealt out when a tab opens
	row.grab_focus()
	if Save.model.chips < before:
		_sold(row, before)

## SOLD: stamped over the line, and the chips run down.
func _sold(row: Button, before: int) -> void:
	var st := Stamp.make("SOLD", Ui.DEBT, 32)
	row.add_child(st)
	st.reset_size()
	st.anchor_left = 0.60          # by anchors: the fresh row has no width yet
	st.anchor_right = 0.60
	st.anchor_top = 0.5
	st.anchor_bottom = 0.5
	st.offset_left = 0.0
	st.offset_right = st.custom_minimum_size.x
	st.offset_top = -st.custom_minimum_size.y * 0.5
	st.offset_bottom = st.custom_minimum_size.y * 0.5
	st.hit.connect(func() -> void: Sfx.play(self, "stamp"))
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: chips_label.text = "%d CHIPS" % int(k), float(before), float(Save.model.chips), 0.4)
	tw.tween_interval(0.7)
	tw.tween_callback(func() -> void:
		if is_instance_valid(st):
			st.create_tween().tween_property(st, "modulate:a", 0.0, 0.25))

func close() -> void:
	get_tree().call_group("hud", "pop_modal", self)
	closed.emit()
	queue_free()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
