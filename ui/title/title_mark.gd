class_name TitleMark
extends Control
## The game's name. The O in SECONDS is a clock: its red hand ticks once a second, and it is always a little late.
const S := 92
func _init() -> void:
	custom_minimum_size = Vector2(600, 186)

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	for l in [["BORROWED", 78.0], ["SECONDS", 168.0]]:
		draw_string_outline(Ui.TITLE, Vector2(0, l[1]), l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, S, 10, Color(Ui.INK, 0.9))
		draw_string(Ui.TITLE, Vector2(0, l[1]), l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, S, Ui.PAPER if l[0] == "BORROWED" else Color(1.0, 0.78, 0.45))
	var x0 := Ui.TITLE.get_string_size("SEC", HORIZONTAL_ALIGNMENT_LEFT, -1, S).x
	var x1 := Ui.TITLE.get_string_size("SECO", HORIZONTAL_ALIGNMENT_LEFT, -1, S).x
	var c := Vector2((x0 + x1) * 0.5, 168.0 - S * 0.35)
	var t := Time.get_ticks_msec() / 1000.0
	var tick := floorf(t) + minf(fposmod(t, 1.0) * 9.0, 1.0)
	var d := Vector2.from_angle(-PI / 2 + TAU * tick / 60.0)
	draw_line(c - d * 5.0, c + d * S * 0.19, Ui.DEBT, 4.0, true)
	draw_circle(c, 4.0, Ui.DEBT)
	# Underline like the brass plaque on a mechanical clock.
	draw_line(Vector2(0, 181), Vector2(548, 181), Color(Ui.BRASS, 0.6), 2.0, true)
	for i in 12:
		draw_line(Vector2(i * 13.0, 185), Vector2(i * 13.0, 189), Color(Ui.TIME, 0.6 if i % 3 == 0 else 0.28), 1.0, true)
