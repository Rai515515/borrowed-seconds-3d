@tool
class_name TicketBox
extends StyleBox
## The game's box shapes, drawn as lines and areas so they stay sharp on every screen.
## TICKET: a pawn ticket, sides bitten by a punch. RECEIPT: paper torn at top and bottom.
## SLANT: a button or bar whose right end leans like a clock hand at one o'clock (the same angle as the cut in the font).
enum Kind {TICKET, RECEIPT, SLANT}
const LEAN := 0.577          # tan 30 degrees
var kind: Kind = Kind.TICKET
var fill: Color = Color.BLACK:
	set(v):
		if v != fill:
			fill = v
			emit_changed()
var line: Color = Color.TRANSPARENT
var accent: Color = Color.TRANSPARENT:
	set(v):
		if v != accent:
			accent = v
			emit_changed()
var line_w: float = 1.5
var accent_w: float = 5.0
var shadow: float = 0.0
var max_lean: float = 26.0
var etched: bool = false
var print_tex: Texture2D          # banknote lines or paper grain over the fill
var print_col: Color = Color.WHITE
var print_px: float = 0.0          # width of one sheet in pixels (0 = stretched over the box)

static func make(k: Kind, fill_c: Color, line_c: Color = Color.TRANSPARENT, accent_c: Color = Color.TRANSPARENT, pad: Vector2 = Vector2.ZERO) -> TicketBox:
	var b := TicketBox.new()
	b.kind = k
	b.fill = fill_c
	b.line = line_c
	b.accent = accent_c
	b.content_margin_left = pad.x
	b.content_margin_right = pad.x
	b.content_margin_top = pad.y
	b.content_margin_bottom = pad.y
	return b

func _outline(r: Rect2) -> PackedVector2Array:
	var p := PackedVector2Array()
	match kind:
		Kind.TICKET:
			const R := 5.0
			var n := maxi(int((r.size.y - 24.0) / 18.0), 1)
			var step := (r.size.y - 24.0) / n
			p.append(r.position)
			p.append(Vector2(r.end.x, r.position.y))
			for side in [1.0, -1.0]:
				var x: float = r.end.x if side > 0.0 else r.position.x
				for i in n:
					var y := r.position.y + 12.0 + step * (i + 0.5) if side > 0.0 else r.end.y - 12.0 - step * (i + 0.5)
					for k in 7:
						var a := -PI / 2 + PI * k / 6.0
						p.append(Vector2(x - side * cos(a) * R, y + side * sin(a) * R))
				p.append(Vector2(x, r.end.y if side > 0.0 else r.position.y))
				if side > 0.0:
					p.append(Vector2(r.position.x, r.end.y))
			p.remove_at(p.size() - 1)
		Kind.RECEIPT:
			var n2 := maxi(int(r.size.x / 14.0), 2)
			var w := r.size.x / n2
			for i in n2:
				p.append(Vector2(r.position.x + w * i, r.position.y + 6.0))
				p.append(Vector2(r.position.x + w * (i + 0.5), r.position.y))
			p.append(Vector2(r.end.x, r.position.y + 6.0))
			for i in n2:
				p.append(Vector2(r.end.x - w * i, r.end.y - 6.0))
				p.append(Vector2(r.end.x - w * (i + 0.5), r.end.y))
			p.append(Vector2(r.position.x, r.end.y - 6.0))
		Kind.SLANT:
			var d := minf(minf(r.size.y * LEAN, max_lean), r.size.x)
			p.append(r.position)
			p.append(Vector2(r.end.x, r.position.y))
			if r.size.y * LEAN > max_lean:
				p.append(Vector2(r.end.x, r.end.y - max_lean / LEAN))
			p.append(Vector2(r.end.x - d, r.end.y))
			if r.size.x > d + 0.5:
				p.append(Vector2(r.position.x, r.end.y))
	return p

func _draw(ci: RID, r: Rect2) -> void:
	if r.size.x < 1.0 or r.size.y < 1.0:
		return
	var p := _outline(r)
	if shadow > 0.0:
		var s := PackedVector2Array()
		for q in p:
			s.append(q + Vector2(shadow, shadow))
		RenderingServer.canvas_item_add_polygon(ci, s, PackedColorArray([Color(0, 0, 0, 0.45)]))
	if fill.a > 0.0:
		RenderingServer.canvas_item_add_polygon(ci, p, PackedColorArray([fill]))
	if print_tex != null:
		var uv := PackedVector2Array()
		var ts := print_tex.get_size()
		for q in p:
			if print_px > 0.0:           # laid from the bottom right corner, so the rosette stays in view
				uv.append(Vector2.ONE + (q - r.end) / Vector2(print_px, print_px * ts.y / ts.x))
			else:
				uv.append((q - r.position) / r.size)
		RenderingServer.canvas_item_add_polygon(ci, p, PackedColorArray([print_col]), uv, print_tex.get_rid())
	if accent.a > 0.0:
		if kind == Kind.SLANT:
			RenderingServer.canvas_item_add_rect(ci, Rect2(r.position, Vector2(accent_w, r.size.y)), accent)
		else:
			RenderingServer.canvas_item_add_rect(ci, Rect2(r.position + Vector2(14, 12), Vector2(r.size.x - 28, 3)), accent)
	if etched and r.size.x >= 72.0 and r.size.y >= 28.0:
		# Micro registration marks on the printed stock, away from content.
		var ink := Color(Ui.INK, 0.35) if kind == Kind.RECEIPT else Color(accent if accent.a > 0.0 else Ui.BRASS, 0.42)
		var x := r.position.x + 13.0
		var y := r.end.y - 8.0
		for i in 5:
			RenderingServer.canvas_item_add_rect(ci, Rect2(x + i * 5.0, y - (3.0 if i % 2 == 0 else 1.0), 2.0, 4.0 if i % 2 == 0 else 2.0), ink)
		if kind == Kind.TICKET:
			RenderingServer.canvas_item_add_rect(ci, Rect2(r.end.x - 58, r.position.y + 19, 42, 1), ink)
			for i in 4:
				RenderingServer.canvas_item_add_rect(ci, Rect2(r.end.x - 56 + i * 10, r.position.y + 22, 6, 2), ink)
	if line.a > 0.0:
		p.append(p[0])
		RenderingServer.canvas_item_add_polyline(ci, p, PackedColorArray([line]), line_w, true)
