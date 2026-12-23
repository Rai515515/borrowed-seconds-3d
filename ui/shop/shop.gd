class_name Shop
extends CanvasLayer
## "Pawn & Seconds". Three tabs; keyboard (arrows / WASD, Enter, Esc) or pad (stick, A, Start).
signal closed
const TABS := ["Attributes", "Moves", "Consumables"]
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
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(760, 520)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.09, 0.97)
	sb.border_color = Color(1.0, 0.75, 0.2)
	sb.set_border_width_all(3)
	sb.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var title := Label.new()
	title.text = ShopData.STORES[store]["name"]
	title.add_theme_font_size_override("font_size", 30)
	v.add_child(title)
	chips_label = Label.new()
	chips_label.add_theme_font_size_override("font_size", 20)
	v.add_child(chips_label)
	var tabs := HBoxContainer.new()
	v.add_child(tabs)
	tabs.visible = _tabbed()
	for i in TABS.size():
		var b := Button.new()
		b.text = TABS[i]
		b.custom_minimum_size = Vector2(230, 36)
		b.pressed.connect(show_tab.bind(i))
		tabs.add_child(b)
		tab_buttons.append(b)
	list = VBoxContainer.new()
	list.custom_minimum_size = Vector2(700, 320)
	v.add_child(list)
	var leave := Button.new()
	leave.name = "Leave"
	leave.text = "Leave the shop (Esc)"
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

func label_for(id: String) -> String:
	var m: SaveModel = Save.model
	var price := m.price(id)
	var tag := "%d chips" % price
	var entry: Dictionary
	if ShopData.ATTRIBUTES.has(id):
		entry = ShopData.ATTRIBUTES[id]
		tag = "lv %d/3   " % m.level(id) + (tag if price >= 0 else "MAX")
	elif ShopData.MOVES.has(id):
		entry = ShopData.MOVES[id]
		if price < 0:
			tag = "OWNED"
	elif ShopData.COATS.has(id):
		entry = ShopData.COATS[id]
		if price < 0:
			tag = "WEARING" if m.coat == id else "OWNED: put on"
	else:
		entry = ShopData.CONSUMABLES[id]
		if price < 0:
			tag = "CARRYING"
	var how := "  [%s]" % entry["input"] if entry.has("input") else ""
	return "%s%s\n%s        %s" % [entry["name"], how, entry["effect"], tag]

func show_tab(t: int) -> void:
	tab = t
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	for id in ids_in(t):
		var b := Button.new()
		b.text = label_for(id)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(700, 56)
		b.set_meta("id", id)
		var p: int = Save.model.price(id)
		b.modulate = Color(1, 1, 1, 1.0 if p >= 0 and p <= Save.model.chips else 0.55)
		b.pressed.connect(purchase.bind(id))
		list.add_child(b)
	chips_label.text = "Chips: %d" % Save.model.chips
	(load("res://ui/touch/touch_controls.gd") as GDScript).fit(self)

func purchase(id: String) -> void:
	var idx := ids_in(tab).find(id)
	var had: bool = Save.model.owns(id)
	if ShopData.COATS.has(id) and (had or Save.buy(id)):
		Save.model.coat = "" if Save.model.coat == id else id
		Save.write()
		get_tree().call_group("player", "wear_coat")
		Sfx.play(self, "pickup")
	elif Save.buy(id):
		Sfx.play(self, "pickup")
	else:
		Sfx.play(self, "block")
	show_tab(tab)
	(list.get_child(idx) as Button).grab_focus()

func close() -> void:
	get_tree().call_group("hud", "pop_modal", self)
	closed.emit()
	queue_free()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
