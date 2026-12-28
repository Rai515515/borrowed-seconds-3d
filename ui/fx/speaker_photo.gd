class_name SpeakerPhoto
extends Control
## The face of whoever is talking, as a ticket photo. A new face arrives in two halves that click together.
var tex: Texture2D
var who: String = ""
var talking: bool = false
var age: float = 1.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func show_who(speaker: String) -> void:
	if speaker == who:
		return
	who = speaker
	tex = Ui.photo(speaker)
	visible = tex != null
	age = 0.0
	queue_redraw()

func _process(delta: float) -> void:
	if tex != null and (age < 0.3 or talking):
		age += delta
		queue_redraw()

func _half(top: bool, off: Vector2) -> void:
	var s := size
	var x0 := s.x * 0.5 + s.y * TicketBox.LEAN * 0.5
	var x1 := s.x * 0.5 - s.y * TicketBox.LEAN * 0.5
	var p := PackedVector2Array([Vector2.ZERO, Vector2(x0, 0), Vector2(x1, s.y), Vector2(0, s.y)] if top else [Vector2(x0, 0), Vector2(s.x, 0), s, Vector2(x1, s.y)])
	var uv := PackedVector2Array()
	var at := PackedVector2Array()
	for q in p:
		uv.append(q / s)
		at.append(q + off)
	draw_polygon(at, PackedColorArray([Color(1, 1, 1, clampf(age / 0.08, 0.0, 1.0))]), uv, tex)

func _draw() -> void:
	if tex == null or size.x < 4.0:
		return
	var d := 34.0 * pow(1.0 - clampf(age / 0.20, 0.0, 1.0), 3.0)
	_half(true, Vector2(d * 0.5, -d * 0.866))
	_half(false, Vector2(-d * 0.5, d * 0.866))
	var col := Ui.voice(who)
	if age >= 0.2:
		draw_rect(Rect2(Vector2.ZERO, size), Color(col, 0.75), false, 2.0)
		draw_rect(Rect2(0, 0, size.x, 5), Color(Ui.INK, 0.78))
		for i in 4:
			draw_rect(Rect2(4 + i * 7, 1, 4, 2), Color(col, 0.78))
	if talking:                                       # a small voice meter
		for i in 5:
			var h := 3.0 + 11.0 * absf(sin(age * (9.0 + i * 2.3) + i * 1.7))
			draw_rect(Rect2(6.0 + i * 6.0, size.y - 6.0 - h, 4.0, h), col)
