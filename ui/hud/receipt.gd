class_name Receipt
extends VBoxContainer
## Prints a result text as a receipt, line by line. First line = heading and, after wide spaces, the word on the stamp;
## "Name      value" lines get a dotted line. The stamp comes down last.
var stamp: Stamp
var _left: Array[Control] = []
var _t: float = 0.0
const LINE_S := 0.07

static func print_on(text: String) -> Receipt:
	var r := Receipt.new()
	r.add_theme_constant_override("separation", 3)
	var wide := RegEx.create_from_string("\\s{2,}")
	var first := true
	var verdict := ""
	for raw in text.split("\n"):
		var parts := wide.sub(raw.strip_edges(), "\t").split("\t")
		if raw.strip_edges() == "":
			if not first:
				r.add_child(Cut.new())
			continue
		if first:
			first = false
			var top := HBoxContainer.new()
			var h := Ui.label(parts[0], 34, Ui.INK, true)
			h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			top.add_child(h)
			top.add_child(Ui.label("PAWN & SECONDS", 15, Color(Ui.INK, 0.6), true))
			r.add_child(top)
			if parts.size() > 1:
				verdict = parts[1]
		elif parts.size() > 1:
			r.add_child(Line.make(parts[0], parts[1]))
		else:
			var l := Ui.label(parts[0], 20, Ui.INK)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 380
			r.add_child(l)
	for c in r.get_children():
		r._left.append(c)
	if verdict != "":
		var gap := Control.new()
		gap.custom_minimum_size.y = 8
		r.add_child(gap)
		var wait := (r._left.size() + 2) * LINE_S + 0.25
		r.stamp = Stamp.make(verdict, Standing.ink_of(verdict), 42, wait)
		r.stamp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		r.add_child(r.stamp)
		var why = Standing.JOB.find_key(verdict)
		if why != null:
			var n := Ui.label(Standing.NOTE[why], 17, Color(Ui.INK, 0.75))
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			r.add_child(n)
			n.modulate.a = 0.0
			r.stamp.hit.connect(func() -> void: n.create_tween().tween_property(n, "modulate:a", 1.0, 0.3))
	var bars := Bars.new()
	r.add_child(bars)
	r._left.append(bars)
	for c in r._left:
		c.modulate.a = 0.0
	return r

func _process(delta: float) -> void:
	if _left.is_empty():
		return
	_t += delta
	if _t >= LINE_S:
		_t = 0.0
		(_left.pop_front() as Control).modulate.a = 1.0
		Sfx.play(self, "tick")

class Line extends Control:
	var a := ""
	var b := ""
	static func make(x: String, y: String) -> Line:
		var l := Line.new()
		l.a = x
		l.b = y
		l.custom_minimum_size = Vector2(420, 26)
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

class Cut extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(0, 12)
	func _draw() -> void:
		draw_dashed_line(Vector2(0, 6), Vector2(size.x, 6), Color(Ui.INK, 0.55), 1.5, 6.0)

class Bars extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(0, 30)
	func _draw() -> void:
		var x := 0.0
		var i := 0
		while x < size.x - 4.0:
			var w := float([2, 1, 3, 1, 1, 4, 2, 1][(i * 5 + i / 3) % 8])
			draw_rect(Rect2(x, 8, w, 20), Ui.INK)
			x += w + float([2, 3, 2, 4, 2][i % 5])
			i += 1
