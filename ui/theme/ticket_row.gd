class_name TicketRow
extends Button
## One line of a ticket: number, name, small print, and on the right a price, a rank or a note.
var lead: String = ""
var title: String = ""
var sub: String = ""
var note: String = ""            # right side
var note_col: Color = Ui.BRASS
var chip: bool = false           # a chip before the note
var pips: Vector2i = Vector2i.ZERO     # filled, of

static func make(t: String, s: String = "", n: String = "", h: float = 54.0) -> TicketRow:
	var r := TicketRow.new()
	r.title = t
	r.sub = s
	r.note = n
	r.custom_minimum_size = Vector2(0, h)
	r.tooltip_text = ""
	return r

func _draw() -> void:
	var lit := has_focus() or is_hovered() or button_pressed
	var a := 0.40 if disabled else 1.0
	var main := Ui.INK if lit else Color(Ui.PAPER, a)
	var small := Color(Ui.INK, 0.78) if lit else Color(Ui.DIM, a)
	var x := 20.0
	var mid := size.y * 0.5
	if lead != "":
		Ui.text(self, Ui.TITLE, Vector2(x, mid + 9), lead, 24, Color(main, 0.55 * main.a) if not lit else Ui.INK)
		x += 48.0
	if sub == "":
		Ui.text(self, Ui.TITLE, Vector2(x, mid + 8), title, 22, main)
	else:
		var tw := Ui.text(self, Ui.TITLE, Vector2(x, mid - 3), title, 20, main)
		Ui.text(self, Ui.TEXT, Vector2(x, mid + 18), sub, 16, small)
		for i in pips.y:
			var p := Rect2(x + tw + 16 + i * 15, mid - 16, 10, 12)
			if i < pips.x:
				draw_rect(p, main)
			else:
				draw_rect(p, Color(main, 0.5), false, 1.5)
	if note != "":
		var nc := Ui.INK if lit else Color(note_col, a)
		var w := Ui.TITLE.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var nx := size.x - 34 - w
		Ui.text(self, Ui.TITLE, Vector2(nx, mid + 8), note, 22, nc)
		if chip:
			var c := Vector2(nx - 18, mid)
			var pts := PackedVector2Array()
			for i in 6:
				pts.append(c + Vector2.from_angle(TAU * i / 6.0) * 9.0)
			draw_colored_polygon(pts, nc)
