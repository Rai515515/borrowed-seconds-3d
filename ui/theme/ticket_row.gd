class_name TicketRow
extends Button
## One line of a ticket: number, name, small print, and on the right a price, a stamp or a note. The lines are dealt out one
## after another; the one you point at slides out and a glint runs over it.
var lead: String = ""
var title: String = ""
var sub: String = ""
var note: String = ""            # right side
var note_col: Color = Ui.BRASS
var chip: bool = false           # a chip before the note
var seal: String = ""            # rating letter: a seal before the note
var icon_tex: Texture2D
var small_note: bool = false     # the note is plain small print
var pips: Vector2i = Vector2i.ZERO     # filled, of
var _in: float = 0.0
var _lit: float = 0.0
var _glint: float = 1.0

static func make(t: String, s: String = "", n: String = "", h: float = 54.0) -> TicketRow:
	var r := TicketRow.new()
	r.title = t
	r.sub = s
	r.note = n
	r.custom_minimum_size = Vector2(0, h)
	r.tooltip_text = t + ("\n" + s if s != "" else "")
	return r

func _ready() -> void:
	_in = -0.035 * get_index()
	self_modulate.a = 0.0
	focus_entered.connect(func() -> void:
		_glint = 0.0
		if _in >= 0.16:
			Sfx.play(self, "tick"))

## Already on the table: no arrival.
func settle() -> void:
	_in = 1.0
	_glint = 1.0
	self_modulate.a = 1.0
	queue_redraw()

func _process(delta: float) -> void:
	var lit := 1.0 if not disabled and (has_focus() or is_hovered()) else 0.0
	if _in >= 0.16 and _lit == lit and _glint >= 1.0:
		return
	_in += delta
	_lit = move_toward(_lit, lit, delta * 9.0)
	_glint = minf(_glint + delta * 2.6, 1.0)
	self_modulate.a = clampf(_in / 0.16, 0.0, 1.0)
	queue_redraw()

func _draw() -> void:
	var lit := not disabled and (has_focus() or is_hovered() or button_pressed)
	var a := 0.40 if disabled else 1.0
	var main := Ui.INK if lit else Color(Ui.PAPER, a)
	var small := Color(Ui.INK, 0.78) if lit else Color(Ui.DIM, a)
	var arrive := pow(1.0 - clampf(_in / 0.16, 0.0, 1.0), 2.0)
	if _glint < 1.0 and lit:
		var gx := lerpf(-60.0, size.x, _glint)
		var d := size.y * TicketBox.LEAN
		var x0 := clampf(gx + d, 5.0, size.x - d)
		var x1 := clampf(gx + d + 34.0, 5.0, size.x - d)
		if x1 > x0 + 1.0:
			draw_colored_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(maxf(x1 - d, 5.0), size.y), Vector2(maxf(x0 - d, 5.0), size.y)]), Color(1, 1, 1, 0.55))
	var x := 20.0 + 9.0 * _lit - 46.0 * arrive
	var mid := size.y * 0.5
	if lead != "":
		Ui.text(self, Ui.TITLE, Vector2(x, mid + 9), lead, 24, Color(main, 0.55 * main.a) if not lit else Ui.INK)
		x += 48.0
	if icon_tex != null:
		draw_texture_rect(icon_tex, Rect2(x - 4, mid - 20, 40, 40), false, Ui.INK if lit else Color(Ui.BRASS, a))
		x += 50.0
	var note_font: Font = Ui.TEXT if small_note else Ui.TITLE
	var note_fs := 17 if small_note else (22 if title != "" and lead == "" else 19)
	var note_width := note_font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, note_fs).x if note != "" else 0.0
	var badge_width := 26.0 if chip or seal != "" else 0.0
	var text_end := maxf(x, size.x - 44.0 - note_width - badge_width)
	var pip_width := pips.y * 15.0 + 12.0 if pips.y > 0 else 0.0
	if sub == "":
		var fitted := Ui.fit_line(Ui.TITLE, title, maxf(0.0, text_end - x), 22, 16)
		Ui.text(self, Ui.TITLE, Vector2(x, mid + 8), fitted[0], fitted[1], main)
	else:
		var fitted := Ui.fit_line(Ui.TITLE, title, maxf(0.0, text_end - x - pip_width), 20, 16)
		var tw := Ui.text(self, Ui.TITLE, Vector2(x, mid - 3), fitted[0], fitted[1], main)
		var detail := Ui.fit_line(Ui.TEXT, sub, maxf(0.0, text_end - x), 16, 14)
		Ui.text(self, Ui.TEXT, Vector2(x, mid + 18), detail[0], detail[1], small)
		for i in pips.y:
			var p := Rect2(minf(x + tw + 12, text_end - pip_width) + i * 15, mid - 16, 10, 12)
			if i < pips.x:
				draw_rect(p, main)
			else:
				draw_rect(p, Color(main, 0.5), false, 1.5)

	if note != "":
		var nc := Ui.INK if lit else Color(note_col, a)
		var nfs := 22 if title != "" and lead == "" else 19
		var nf: Font = Ui.TEXT if small_note else Ui.TITLE
		if small_note:
			nfs = 17
		var w := nf.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, nfs).x
		var nx := size.x - 34 - w + 46.0 * arrive
		Ui.text(self, nf, Vector2(nx, mid + 8), note, nfs, nc)
		if seal != "":
			Standing.seal(self, Vector2(nx - 20, mid), 9.0, seal, nc)
		if chip:
			var c := Vector2(nx - 18, mid)
			var pts := PackedVector2Array()
			for i in 6:
				pts.append(c + Vector2.from_angle(TAU * i / 6.0) * 9.0)
			draw_colored_polygon(pts, nc)
