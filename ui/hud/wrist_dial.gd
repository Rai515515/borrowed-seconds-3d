class_name WristDial
extends Control
## The Dial on Dex's wrist: seconds left run clockwise in blue; past zero it runs backwards in red, as a debt.
func _draw() -> void:
	var c := size * 0.5
	var r := size.x * 0.5 - 3.0
	var owing := TimeDebt.debt > 0.05
	var glitched := owing and TimeDebt.debt >= TimeDebt.PURPLE_AT and TimeDebt.glitch_radius > 0.0
	var col := Ui.GLITCH if glitched else (Ui.DEBT if owing else (Ui.BRASS if TimeDebt.overclock else Ui.TIME))
	var k := clampf(TimeDebt.debt / TimeDebt.credit_line if owing else TimeDebt.seconds / TimeDebt.max_seconds, 0.0, 1.0)
	draw_circle(c, r, Color(Ui.INK, 0.96))
	draw_arc(c, r + 1, 0, TAU, 48, Color(Ui.BRASS, 0.48), 1.0, true)
	draw_arc(c, r, 0, TAU, 48, Color(Ui.PAPER, 0.65), 1.5, true)
	for i in 12:
		var d := Vector2.from_angle(TAU * i / 12.0)
		draw_line(c + d * (r - 3), c + d * (r - (8 if i % 3 == 0 else 5)), Color(Ui.PAPER, 0.7), 1.5, true)
	draw_arc(c, r - 12, 0, TAU, 40, Color(col, 0.18), 6.0, true)
	var sweep := TAU * k * (-1.0 if owing else 1.0)
	if k > 0.004:
		draw_arc(c, r - 12, -PI / 2, -PI / 2 + sweep, 40, col, 6.0, true)
	var tip := Vector2.from_angle(-PI / 2 + sweep)
	draw_line(c + tip * (r - 19), c + tip * (r - 2), Ui.PAPER, 2.5, true)
	var s := ("-%.1f" % TimeDebt.debt) if owing else "%.1f" % TimeDebt.seconds
	Ui.text(self, Ui.TITLE, c + Vector2(0, 4), s, 23 if s.length() < 4 else 19, col if owing else Ui.PAPER, 1)
	Ui.text(self, Ui.TEXT, c + Vector2(0, 21), "DEBT" if owing else "SEC", 11, col, 1)
	if owing and TimeDebt.credit_line > 0:
		var limit := Vector2.from_angle(-PI / 2 - TAU * clampf(TimeDebt.PURPLE_AT / TimeDebt.credit_line, 0.0, 1.0))
		draw_line(c + limit * (r - 17), c + limit * (r - 5), Ui.GLITCH, 2.0, true)
