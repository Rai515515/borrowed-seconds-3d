class_name Receipt
extends VBoxContainer
## Prints a result text as a receipt. First line = heading (and a stamp after wide spaces); "Name      value" lines get a dotted line.
static func print_on(text: String) -> Receipt:
	var r := Receipt.new()
	r.add_theme_constant_override("separation", 3)
	var wide := RegEx.create_from_string("\\s{2,}")
	var first := true
	for raw in text.split("\n"):
		var parts := wide.sub(raw.strip_edges(), "\t").split("\t")
		if raw.strip_edges() == "":
			if not first:
				r.add_child(Cut.new())
			continue
		if first:
			first = false
			var top := HBoxContainer.new()
			var h := Ui.label(parts[0], 30, Ui.INK, true)
			h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			top.add_child(h)
			if parts.size() > 1:
				top.add_child(Stamp.make(parts[1]))
			r.add_child(top)
		elif parts.size() > 1:
			r.add_child(Line.make(parts[0], parts[1]))
		else:
			var l := Ui.label(parts[0], 20, Ui.INK)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 380
			r.add_child(l)
	r.add_child(Bars.new())
	return r

class Line extends Control:
	var a := ""
	var b := ""
	static func make(x: String, y: String) -> Line:
		var l := Line.new()
		l.a = x
		l.b = y
		l.custom_minimum_size = Vector2(400, 27)
		return l
	func _draw() -> void:
		var w := Ui.text(self, Ui.TEXT, Vector2(0, 20), a, 20, Ui.INK)
		var v := b.split("  ")
		var vw := Ui.TITLE.get_string_size(b, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		Ui.text(self, Ui.TITLE, Vector2(size.x - vw, 20), b, 20, Ui.INK)
		var x := w + 8.0
		while x < size.x - vw - 8.0 and v.size() > 0:
			draw_rect(Rect2(x, 17, 2, 2), Color(Ui.INK, 0.45))
			x += 7.0

class Stamp extends Control:
	var s := ""
	static func make(t: String) -> Stamp:
		var st := Stamp.new()
		st.s = t
		st.custom_minimum_size = Vector2(Ui.TITLE.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 30, 46)
		return st
	func _draw() -> void:
		const RED := Color(0.76, 0.10, 0.22)
		draw_set_transform(size * 0.5, -0.09)
		var r := Rect2(-size * 0.5 + Vector2(4, 2), size - Vector2(8, 4))
		draw_rect(r, RED, false, 3.0)
		Ui.text(self, Ui.TITLE, Vector2(0, 11), s, 30, RED, 1)
		draw_set_transform(Vector2.ZERO)

class Cut extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(0, 12)
	func _draw() -> void:
		draw_dashed_line(Vector2(0, 6), Vector2(size.x, 6), Color(Ui.INK, 0.55), 1.5, 6.0)

class Bars extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(0, 34)
	func _draw() -> void:
		var x := 0.0
		var i := 0
		while x < size.x - 4.0:
			var w := float([2, 1, 3, 1, 1, 4, 2, 1][(i * 5 + i / 3) % 8])
			draw_rect(Rect2(x, 10, w, 22), Ui.INK)
			x += w + float([2, 3, 2, 4, 2][i % 5])
			i += 1
