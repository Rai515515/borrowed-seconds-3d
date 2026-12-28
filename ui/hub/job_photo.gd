class_name JobPhoto
extends Control
## A picture of the place a job is in, pinned to the board: cut at one o'clock, with the job's stamp over it.
var tex: Texture2D
var letter: String = ""
var age: float = 0.0

static func texture(id: String) -> Texture2D:
	var p := "res://assets/ui/jobs/job_%s.jpg" % id
	return load(p) if ResourceLoader.exists(p) else null

func show_job(id: String, rating: String) -> void:
	tex = texture(id)
	letter = rating
	age = 0.0
	queue_redraw()

func _process(delta: float) -> void:
	if age < 0.6:
		age += delta
		queue_redraw()

## The picture inside a leaning frame, slowly closer.
static func leaning(c: CanvasItem, t: Texture2D, r: Rect2, zoom: float, col: Color, lean_l: float, lean_r: float) -> void:
	if r.size.x < lean_l + 4.0 or r.size.y < 4.0:      # nothing to see yet (first frames of the slide)
		return
	var p := TicketBox.rounded_outline(r, 20.0) if lean_l == 0.0 and lean_r == 0.0 else PackedVector2Array([r.position + Vector2(lean_l, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(lean_r, 0), Vector2(r.position.x, r.end.y)])
	var ta := t.get_size().aspect()
	var ra := r.size.aspect()
	var part := Vector2(minf(ra / ta, 1.0), minf(ta / ra, 1.0)) / zoom
	var uv := PackedVector2Array()
	for q in p:
		uv.append((Vector2.ONE - part) * 0.5 + (q - r.position) / r.size * part)
	c.draw_polygon(p, PackedColorArray([col]), uv, t)

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if tex == null:
		draw_colored_polygon(TicketBox.rounded_outline(r, 20.0), Color(Ui.INK2, 0.8))
		Ui.text(self, Ui.TITLE, size * 0.5 + Vector2(0, 14), "?", 44, Ui.DIM, 1)
		return
	var k := 1.0 - pow(1.0 - clampf(age / 0.25, 0.0, 1.0), 3.0)
	leaning(self, tex, r, lerpf(1.18, 1.04, clampf(age / 0.6, 0.0, 1.0)), Color(1, 1, 1, k), 0.0, 0.0)
	var outline := TicketBox.rounded_outline(r, 20.0)
	outline.append(outline[0])
	draw_polyline(outline, Color(Ui.PAPER, 0.60 * k), 1.5, true)
	if letter != "":
		var w := Standing.job(letter)
		var col := Standing.color(letter)
		var s := clampf((age - 0.18) / 0.10, 0.0, 1.0)
		if s > 0.0:
			var fw := Ui.TITLE.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
			draw_set_transform(size * Vector2(0.5, 0.62), -0.10, Vector2.ONE * lerpf(2.2, 1.0, s * s))
			var badge := TicketBox.rounded_outline(Rect2(-fw * 0.5 - 16, -26, fw + 32, 50), 14.0)
			draw_colored_polygon(badge, Color(Ui.INK, 0.86 * s))
			badge.append(badge[0])
			draw_polyline(badge, Color(col, s), 2.0, true)
			Ui.text(self, Ui.TITLE, Vector2(0, 10), w, 30, Color(col, s), 1)
			draw_set_transform(Vector2.ZERO)
