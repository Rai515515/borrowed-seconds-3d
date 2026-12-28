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

func _draw() -> void:
	if tex == null or size.x < 4.0:
		return
	# Rounded photo, crossfade and inset signal marks. UVs follow the same
	# contour so neither image nor frame protrudes beyond the soft corners.
	var p := TicketBox.rounded_outline(Rect2(Vector2.ZERO, size), 16.0)
	var uv := PackedVector2Array()
	for q in p:
		uv.append(q / size)
	draw_polygon(p, PackedColorArray([Color(1, 1, 1, clampf(age / 0.18, 0.0, 1.0))]), uv, tex)
	var col := Ui.voice(who)
	p.append(p[0])
	draw_polyline(p, Color(col, 0.78), 2.0, true)
	if age >= 0.2:
		for i in 4:
			draw_line(Vector2(16 + i * 7, 5), Vector2(20 + i * 7, 5), Color(col, 0.78), 2.0, true)
	if talking:                                       # a small voice meter
		for i in 5:
			var h := 3.0 + 11.0 * absf(sin(age * (9.0 + i * 2.3) + i * 1.7))
			draw_rect(Rect2(6.0 + i * 6.0, size.y - 6.0 - h, 4.0, h), col)
