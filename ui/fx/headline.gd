class_name Headline
extends Label
## Big words on the screen. Letters drop in one by one like the flaps of a station clock, on a dark band cut at one o'clock.
var age: float = 9.0
var col: Color = Ui.PAPER
var band: bool = true
var _ink := Color(0, 0, 0, 0)

func _init() -> void:
	add_theme_color_override("font_color", _ink)
	add_theme_color_override("font_outline_color", _ink)

func strike(text_now: String) -> void:
	text = text_now
	age = 0.0
	queue_redraw()

func _process(delta: float) -> void:
	if visible and age < 3.0:
		age += delta
		queue_redraw()

func _draw() -> void:
	if text == "":
		return
	var f := Ui.TITLE
	var fs := get_theme_font_size("font_size")
	var lines := PackedStringArray()
	for para in text.split("\n"):
		var row := ""
		for w in para.split(" "):
			var next := w if row == "" else row + " " + w
			if row != "" and size.x > 10.0 and autowrap_mode != TextServer.AUTOWRAP_OFF and f.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x:
				lines.append(row)
				row = w
			else:
				row = next
		lines.append(row)
	var lh := f.get_height(fs)
	if band:
		var g := 1.0 - pow(1.0 - clampf(age / 0.22, 0.0, 1.0), 3.0)
		var widest := 0.0
		for l in lines:
			widest = maxf(widest, f.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		var hw := (widest * 0.5 + 46.0) * g
		var h := lh * lines.size()
		var lean := h * TicketBox.LEAN * 0.5
		var m := size.x * 0.5
		draw_colored_polygon(PackedVector2Array([Vector2(m - hw + lean, 0), Vector2(m + hw + lean, 0), Vector2(m + hw - lean, h), Vector2(m - hw - lean, h)]), Color(Ui.INK, 0.74))
		draw_line(Vector2(m - hw + lean, 0), Vector2(m - hw - lean, h), Ui.BRASS, 4.0, true)
		draw_line(Vector2(m + hw + lean, 0), Vector2(m + hw - lean, h), Ui.BRASS, 4.0, true)
		if hw > 40:
			draw_line(Vector2(m - hw + lean + 8, 3), Vector2(m + hw + lean - 12, 3), Color(Ui.TIME, 0.30), 1.0, true)
			draw_line(Vector2(m - hw - lean + 12, h - 3), Vector2(m + hw - lean - 8, h - 3), Color(Ui.BRASS, 0.35), 1.0, true)
	var n := 0
	for i in lines.size():
		var x := (size.x - f.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) * 0.5
		var y := lh * i + f.get_ascent(fs)
		for j in lines[i].length():
			var ch := lines[i][j]
			var k := clampf((age - 0.05 - n * 0.018) / 0.14, 0.0, 1.0)
			var e := 1.0 - pow(1.0 - k, 3.0)
			if k > 0.0 and ch != " ":
				draw_set_transform(Vector2(x, y - fs * 0.5 * (1.0 - e)), 0.0, Vector2(1.0, lerpf(0.25, 1.0, e)))
				draw_char_outline(f, Vector2.ZERO, ch, fs, 8, Color(Ui.INK, 0.9 * k))
				draw_char(f, Vector2.ZERO, ch, fs, Ui.BRASS.lerp(col, clampf((age - 0.2 - n * 0.018) / 0.2, 0.0, 1.0)))
			x += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			n += 1
	draw_set_transform(Vector2.ZERO)
