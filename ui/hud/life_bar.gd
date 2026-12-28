class_name LifeBar
extends ProgressBar
## Health with a heartbeat running through it, faster when there is less left. What you just lost stays white for a moment.
var ghost: float = 1.0
var _wait: float = 0.0
var _t: float = 0.0
var _last: float = 1.0

func _process(delta: float) -> void:
	_t += delta * lerpf(2.6, 0.9, value)
	if value < _last - 0.001:
		_wait = 0.45
	_last = value
	_wait -= delta
	if ghost < value:
		ghost = value
	elif _wait <= 0.0:
		ghost = move_toward(ghost, value, delta * 0.9)
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	if ghost > value + 0.002:
		var a := w * value
		var b := w * ghost
		var d := h * TicketBox.LEAN
		draw_colored_polygon(PackedVector2Array([Vector2(a, 0), Vector2(b, 0), Vector2(maxf(b - d, a - d + 1.0), h), Vector2(a - d, h)]), Color(1, 1, 1, 0.9))
	var end := w * value - h * TicketBox.LEAN
	if end < 12.0:
		return
	var pts := PackedVector2Array()
	var x := 0.0
	while x <= end:
		var q := fposmod(x / 74.0 - _t, 1.0)          # one beat every 74 px
		var y := 0.0
		if q > 0.40 and q < 0.62:
			y = [0.0, -0.18, 0.75, -0.62, 0.22, 0.0][int((q - 0.40) / 0.22 * 5.99)]
		pts.append(Vector2(x, h * 0.5 - y * h * 0.5))
		x += 3.0
	draw_polyline(pts, Color(Ui.INK, 0.61), 2.0, true)
	# Small quarter marks make the threshold readable without relying on colour.
	for i in range(1, 4):
		var at := w * i / 4.0
		if at < end:
			draw_line(Vector2(at, 2), Vector2(at, h - 2), Color(Ui.INK, 0.26), 1.0, true)
