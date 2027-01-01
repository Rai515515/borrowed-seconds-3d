class_name TouchIcon
extends RefCounted
## A touch button drawn as a small clock: ring, hour marks, picture, and its name underneath.
const TS := preload("res://data/touch/touch_settings.gd")

static func paint(cv: CanvasItem, id: StringName, c: Vector2, r: float, down: bool, op: float, name: String, batch: DialBatch = null, words: Array[Callable] = []) -> void:
	# With a batch, shapes are only collected and the name is queued in `words`: the caller flushes, then writes.
	var g := batch if batch != null else DialBatch.new()
	var up := TS.COLOR_BTN_UP
	g.circle(c, r, Color(Ui.BRASS, 0.85 * op) if down else Color(up, maxf(float(TS.ALPHA["btn_fill_up"]), 0.42) * op))
	var borrow_col := Ui.TIME if TimeDebt.debt <= 0.05 else Ui.DEBT
	var ring := Color({&"borrow": borrow_col, &"heal": Ui.LIFE, &"attack": Ui.BRASS, &"gun": Ui.BRASS, &"lock_on": Ui.TIME, &"dodge": Ui.TIME, &"special": Ui.BRASS, &"slam": Ui.BRASS}.get(id, Ui.PAPER), 0.92 * op)
	g.arc(c, maxf(r - 6.0, 2.0), 0, TAU, 40, Color(ring, 0.25 * op), 1.0)
	g.arc(c, r - 1.5, 0, TAU, 48, ring, 2.0)
	for i in 12:
		var d := Vector2.from_angle(TAU * i / 12.0)
		g.line(c + d * (r - 4), c + d * (r - (r * 0.17 if i % 3 == 0 else r * 0.11)), Color(ring, ring.a * 0.7), 1.5)
	var ink := Color(Ui.INK if down else Color(Ui.PAPER).lerp(ring, 0.24), op)
	var k := r * 0.40
	_icon(g, id, c + Vector2(0, 0 if id == &"pause" else -r * 0.13), k, ink, maxf(r * 0.085, 2.0), op, down)
	if id != &"pause":
		var fs := int(r * (0.25 if id == &"attack" else 0.28))
		var fitted := Ui.fit_line(Ui.TITLE, name, r * 1.55, fs, maxi(9, fs - 3))
		var write := func() -> void: Ui.text(cv, Ui.TITLE, c + Vector2(0, r * 0.62), fitted[0], fitted[1], ink, 1)
		if batch != null:
			words.append(write)
		else:
			g.flush(cv)
			write.call()
	elif batch == null:
		g.flush(cv)

static func _icon(g: DialBatch, id: StringName, c: Vector2, k: float, col: Color, w: float, op: float, down: bool) -> void:
	match id:
		&"special", &"slam":   # two chevrons: up to launch, down to slam
			var dir := -1.0 if id == &"special" else 1.0
			for i in 2:
				var y := c.y + dir * (float(i) - 0.5) * k * 0.62
				g.stroke(PackedVector2Array([Vector2(c.x - k * 0.62, y - dir * k * 0.3), Vector2(c.x, y + dir * k * 0.3), Vector2(c.x + k * 0.62, y - dir * k * 0.3)]), col, w * 1.15)
		&"more":
			for j in 3:
				g.circle(c + Vector2((j - 1) * k * 0.65, 0.0), maxf(2.0, k * 0.15), col)
		&"attack":          # a slash: a thin moon
			var p := PackedVector2Array()
			for i in 15:
				p.append(c + Vector2.from_angle(lerpf(-2.5, 0.5, i / 14.0)) * k * 1.12 + Vector2(-k * 0.1, k * 0.25))
			for i in range(13, 0, -1):
				var a := lerpf(-2.5, 0.5, i / 14.0)
				p.append(c + Vector2.from_angle(a) * k * (1.12 - 0.42 * sin(PI * i / 14.0)) + Vector2(-k * 0.1, k * 0.25))
			g.polygon(p, col)
		&"dodge":           # leaving in a hurry
			for i in 3:
				var x := c.x + (i - 1) * k * 0.62
				g.stroke(PackedVector2Array([Vector2(x - k * 0.28, c.y - k * 0.6), Vector2(x + k * 0.28, c.y), Vector2(x - k * 0.28, c.y + k * 0.6)]), Color(col, col.a * (0.4 + 0.3 * i)), w)
		&"jump":
			g.stroke(PackedVector2Array([c + Vector2(-k * 0.7, -k * 0.05), c + Vector2(0, -k * 0.75), c + Vector2(k * 0.7, -k * 0.05)]), col, w)
			g.line(c + Vector2(0, -k * 0.6), c + Vector2(0, k * 0.45), col, w)
			g.line(c + Vector2(-k * 0.6, k * 0.8), c + Vector2(k * 0.6, k * 0.8), col, w)
		&"gun":
			g.rect(Rect2(c + Vector2(-k * 0.85, -k * 0.5), Vector2(k * 1.75, k * 0.5)), col)
			g.polygon(PackedVector2Array([c + Vector2(-k * 0.75, 0), c + Vector2(-k * 0.15, 0), c + Vector2(-k * 0.35, k * 0.8), c + Vector2(-k * 0.95, k * 0.8)]), col)
			g.arc(c + Vector2(k * 0.05, k * 0.05), k * 0.3, 0, PI * 0.9, 10, col, w * 0.7)
		&"lock_on":
			g.arc(c, k * 0.62, 0, TAU, 28, col, w)
			for i in 4:
				var d := Vector2.from_angle(TAU * i / 4.0)
				g.line(c + d * k * 0.4, c + d * k * 1.02, col, w)
		&"borrow":          # the Dial, with a second taken out
			g.arc(c, k * 0.8, -PI / 2 + 0.9, PI * 1.5, 28, col, w)
			g.line(c, c + Vector2(0, -k * 0.55), col, w)
			g.line(c, c + Vector2(k * 0.4, k * 0.2), Color(Ui.INK if down else Ui.DEBT, op), w)
		&"heal":
			g.rect(Rect2(c - Vector2(k * 0.24, k * 0.75), Vector2(k * 0.48, k * 1.5)), col)
			g.rect(Rect2(c - Vector2(k * 0.75, k * 0.24), Vector2(k * 1.5, k * 0.48)), col)
		&"weapon_switch":
			for s in [-1.0, 1.0]:
				var y: float = c.y + s * k * 0.36
				g.line(Vector2(c.x - k * 0.8, y), Vector2(c.x + k * 0.8, y), col, w)
				g.stroke(PackedVector2Array([Vector2(c.x + s * k * 0.4, y - k * 0.36), Vector2(c.x + s * k * 0.85, y), Vector2(c.x + s * k * 0.4, y + k * 0.36)]), col, w)
		&"pause":
			for s in [-1.0, 1.0]:
				g.rect(Rect2(c + Vector2(s * k * 0.42 - k * 0.17, -k * 0.65), Vector2(k * 0.34, k * 1.3)), col)
