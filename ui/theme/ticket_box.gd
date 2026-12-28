@tool
class_name TicketBox
extends StyleBox
## The game's box shapes, drawn as lines and areas so they stay sharp on every screen.
## Precision milled, continuous rounded corners: dark terminal, warm receipt or control.
## Kinds retain their original themes and content margins for all callers.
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
var max_lean: float = 26.0 # retained for existing callers
var corner_radius: float = -1.0 # adaptive by kind unless explicitly set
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

## Continuous superellipse corners, shared with portraits, pills and HUD marks.
## Each corner has a straight tangent at the joins. Clamp for tiny progress fills.
static func rounded_outline(r: Rect2, requested: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	var radius := clampf(requested, 0.0, minf(r.size.x, r.size.y) * 0.499)
	if radius <= 0.5:
		return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var centers := [Vector2(r.end.x - radius, r.position.y + radius),
		Vector2(r.end.x - radius, r.end.y - radius),
		Vector2(r.position.x + radius, r.end.y - radius),
		Vector2(r.position.x + radius, r.position.y + radius)]
	for j in 4:
		for i in range(9):
			var a := -PI * 0.5 + (j + i / 8.0) * PI * 0.5
			var v := Vector2(cos(a), sin(a))
			var q := Vector2(signf(v.x) * pow(absf(v.x), 0.67), signf(v.y) * pow(absf(v.y), 0.67))
			p.append(centers[j] + q * radius)
	return p

func _outline(r: Rect2) -> PackedVector2Array:
	var rad := corner_radius
	if rad < 0.0:
		rad = 26.0 if kind == Kind.TICKET else (22.0 if kind == Kind.RECEIPT else minf(r.size.y * 0.42, 18.0))
	return rounded_outline(r, rad)

func _draw(ci: RID, r: Rect2) -> void:
	if r.size.x < 1.0 or r.size.y < 1.0:
		return
	var p := _outline(r)
	if shadow > 0.0:
		for i in range(3, 0, -1):
			var spread := float(i) * 1.8
			var sr := r.grow(spread)
			sr.position.y += shadow * 0.6
			RenderingServer.canvas_item_add_polygon(ci, _outline(sr), PackedColorArray([Color(0, 0, 0, 0.10 + (3 - i) * 0.055)]))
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
	if accent.a > 0.0 and r.size.x >= 32.0 and r.size.y >= 20.0:
		# Inset luminous capsule: no hard edge breaking the rounded silhouette.
		var ar: Rect2
		if kind == Kind.SLANT:
			ar = Rect2(r.position + Vector2(6, r.size.y * 0.23), Vector2(minf(accent_w, 3.5), r.size.y * 0.54))
		else:
			ar = Rect2(r.position + Vector2(24, 12), Vector2(minf(r.size.x - 48, 76), 3))
		if ar.size.x > 1.0:
			RenderingServer.canvas_item_add_polygon(ci, rounded_outline(ar, 3.0), PackedColorArray([accent]))
	if etched and r.size.x >= 92.0 and r.size.y >= 36.0:
		# Micro registration marks on the printed stock, away from content.
		var ink := Color(Ui.INK, 0.35) if kind == Kind.RECEIPT else Color(accent if accent.a > 0.0 else Ui.BRASS, 0.42)
		var x := r.position.x + 24.0
		var y := r.end.y - 9.0
		for i in 5:
			RenderingServer.canvas_item_add_rect(ci, Rect2(x + i * 5.0, y - (3.0 if i % 2 == 0 else 1.0), 2.0, 4.0 if i % 2 == 0 else 2.0), ink)
		if kind == Kind.TICKET:
			RenderingServer.canvas_item_add_rect(ci, Rect2(r.end.x - 58, r.position.y + 19, 42, 1), ink)
			for i in 4:
				RenderingServer.canvas_item_add_rect(ci, Rect2(r.end.x - 56 + i * 10, r.position.y + 22, 6, 2), ink)
	if line.a > 0.0:
		p.append(p[0])
		RenderingServer.canvas_item_add_polyline(ci, p, PackedColorArray([line]), line_w, true)
