class_name Stamp
extends Control
## A rubber stamp: comes down hard, once, and leaves uneven ink.
var words: String = ""
var ink: Color = Ui.DEBT
var fs: int = 40
var age: float = -1.0        # below zero: still in the air
var landed: bool = false
signal hit

static func make(text: String, col: Color, font_size: int = 40, wait: float = 0.0) -> Stamp:
	var s := Stamp.new()
	s.words = text
	s.ink = col
	s.fs = font_size
	s.age = -wait
	s.custom_minimum_size = Vector2(Ui.TITLE.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + font_size * 1.3, font_size * 1.75)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s

func _process(delta: float) -> void:
	if age < 0.6:
		age += delta
		queue_redraw()
		if age >= 0.10 and not landed:
			landed = true
			hit.emit()

func _draw() -> void:
	if age < 0.0:
		return
	var k := clampf(age / 0.10, 0.0, 1.0)
	var sc := lerpf(2.4, 1.0, k * k)
	draw_set_transform(size * 0.5, -0.075, Vector2(sc, sc))
	var c := Color(ink, ink.a * k)
	var r := Rect2(-size * 0.5 + Vector2(6, 5), size - Vector2(12, 10))
	draw_rect(r, c, false, 4.0)
	draw_rect(r.grow(-6), Color(c, c.a * 0.8), false, 1.5)
	Ui.text(self, Ui.TITLE, Vector2(0, fs * 0.36), words, fs, c, 1)
	if k >= 1.0:                                     # worn rubber: small gaps, always the same ones
		var paper := Color(Ui.PAPER, 0.55)
		for i in 46:
			var h := absf(sin(i * 127.1) * 43758.5)
			var p := Vector2(fposmod(h, 1.0) - 0.5, fposmod(h * 7.13, 1.0) - 0.5) * (r.size - Vector2(8, 8))
			draw_line(p, p + Vector2(3.0 + fposmod(h * 3.7, 5.0), 1), paper, 1.2)
		if age < 0.35:
			var g := (age - 0.10) / 0.25
			draw_rect(r.grow(g * 26.0), Color(ink, 0.5 * (1.0 - g)), false, 2.0)
	draw_set_transform(Vector2.ZERO)
