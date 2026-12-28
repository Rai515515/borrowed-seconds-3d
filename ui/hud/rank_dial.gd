class_name RankDial
extends Control
## Tempo: how you stand with time in this fight. Seven steps round a clock; the hand climbs as you hit, and falls back
## to LATE when you are hit or slow. The word below is the step you are on (data/standing.gd).
var step: int = 0
var k: float = 0.0
var shown: float = 0.0        # the hand follows with a little weight
var kick: float = 0.0
var fell: bool = false

func set_state(i: int, progress: float) -> void:
	if i != step:
		fell = i < step
		kick = 1.0
	step = i
	k = progress

func _process(delta: float) -> void:
	var want := minf(step + k, Standing.STEPS)
	if absf(want - shown) > 0.002 or kick > 0.0 or step >= 5:
		shown = lerpf(shown, want, 1.0 - exp(-14.0 * delta))
		kick = maxf(kick - delta * 3.2, 0.0)
		queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	var r := size.y * 0.5 - 8.0
	var col := Standing.COLORS[step]
	if fell and kick > 0.0:
		c += Vector2(sin(kick * 60.0) * 5.0 * kick, 0)
	draw_circle(c, r + 4.0, Color(Ui.INK, 0.92))
	draw_arc(c, r + 5.5, 0, TAU, 56, Color(Ui.BRASS, 0.45), 1.0, true)
	var seg := TAU / Standing.STEPS
	for i in Standing.STEPS:
		var a := -PI / 2 + seg * i + 0.05
		var b := a + seg - 0.10
		draw_arc(c, r - 5.0, a, b, 14, Color(Ui.PAPER, 0.16), 11.0, true)
		var f := clampf(shown - i, 0.0, 1.0)
		if f > 0.01:
			draw_arc(c, r - 5.0, a, lerpf(a, b, f), 14, Standing.COLORS[i], 11.0, true)
	draw_arc(c, r + 4.0, 0, TAU, 56, Color(Ui.PAPER, 0.55), 1.5, true)
	for i in 28:
		var d := Vector2.from_angle(-PI / 2 + TAU * i / 28.0)
		draw_line(c + d * (r - 14), c + d * (r - (21 if i % 4 == 0 else 17)), Color(Ui.PAPER, 0.5), 1.2, true)
	var t := Time.get_ticks_msec() / 1000.0
	if step >= 5:                                      # near the top the dial throws sparks of light
		for i in 14:
			var g := fposmod(t * 1.6 + i * 0.37, 1.0)
			var d2 := Vector2.from_angle(TAU * i / 14.0 + t * 0.7)
			draw_line(c + d2 * (r + 5 + g * 9), c + d2 * (r + 9 + g * 15), Color(col, 1.0 - g), 2.0, true)
	if kick > 0.0 and not fell:
		draw_arc(c, r + 6 + 26 * (1.0 - kick), 0, TAU, 48, Color(col, kick), 3.0 * kick + 0.5, true)
	var tip := Vector2.from_angle(-PI / 2 + seg * shown)
	draw_line(c - tip * 9, c + tip * (r - 16), Ui.INK, 8.0, true)
	draw_line(c - tip * 9, c + tip * (r - 16), col, 4.0, true)
	draw_circle(c, 7.0, col)
	draw_circle(c, 3.0, Ui.INK)
