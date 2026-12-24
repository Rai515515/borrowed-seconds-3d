class_name RankDial
extends Control
## Style rank as a rubber stamp: the ring closes as the next rank comes near.
var col: Color = Color.WHITE
var k: float = 0.0

func set_state(c: Color, progress: float) -> void:
	if c != col or absf(progress - k) > 0.004:
		col = c
		k = progress
		queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	var r := size.y * 0.5 - 4.0
	draw_circle(c, r, Color(Ui.INK, 0.50))
	draw_arc(c, r, 0, TAU, 56, Color(col, 0.25), 6.0, true)
	draw_arc(c, r, -PI / 2, -PI / 2 + TAU * maxf(k, 0.002), 56, col, 6.0, true)
	draw_arc(c, r - 8, 0, TAU, 56, Color(col, 0.35), 1.0, true)
