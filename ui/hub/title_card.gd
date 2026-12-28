class_name TitleCard
extends Control
## Between two places: the picture of where you are going slides in on the right, the act and the name are struck on the left.
var tex: Texture2D
var words: PackedStringArray
var age: float = 0.0
var big: Headline

static func open(layer: CanvasLayer, title: String, picture: Texture2D) -> TitleCard:
	var t := TitleCard.new()
	t.words = title.split("\n")
	t.tex = picture
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(t)
	return t

func _ready() -> void:
	var name_l := words[words.size() - 1]
	var fs := 92
	while Ui.TITLE.get_string_size(name_l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 640.0:
		fs -= 6
	big = Headline.new()
	big.band = false
	big.add_theme_font_override("font", Ui.TITLE)
	big.add_theme_font_size_override("font_size", fs)
	big.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(big)
	big.text = name_l
	big.reset_size()
	big.visible = false
	Sfx.play(self, "stamp")

func _process(delta: float) -> void:
	var before := age
	age += delta
	if before < 0.22 and age >= 0.22:
		big.visible = true
		big.strike(big.text)
	big.position = Vector2(78, size.y * 0.5 - big.size.y * 0.42)
	queue_redraw()

func _draw() -> void:
	var k := 1.0 - pow(1.0 - clampf(age / 0.32, 0.0, 1.0), 3.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(Ui.INK, minf(k * 1.6, 1.0)))
	var lean := size.y * TicketBox.LEAN
	if tex != null:
		var x := lerpf(size.x + lean, size.x * 0.40, k)
		JobPhoto.leaning(self, tex, Rect2(x, 0, size.x - x + lean, size.y), 1.02 + age * 0.02, Color(1, 1, 1, 0.92 * k), lean, 0.0)
		draw_line(Vector2(x + lean, 0), Vector2(x, size.y), Ui.BRASS, 6.0, true)
		draw_line(Vector2(x + lean - 22, 0), Vector2(x - 22, size.y), Color(Ui.BRASS, 0.5), 2.0, true)
		draw_polygon(PackedVector2Array([Vector2(x + lean, 0), Vector2(x + lean + 380, 0), Vector2(x + 380, size.y), Vector2(x, size.y)]),
			PackedColorArray([Color(Ui.INK, 0.95), Color(Ui.INK, 0.0), Color(Ui.INK, 0.0), Color(Ui.INK, 0.95)]))
	else:
		draw_texture_rect(Ui.SEAL, Rect2(size.x - 560, size.y * 0.5 - 330, 660, 660), false, Color(Ui.BRASS, 0.30 * k))
	var y := size.y * 0.5 - big.size.y * 0.42 - 16.0
	for i in range(words.size() - 2, -1, -1):
		Ui.text(self, Ui.TITLE, Vector2(82 - 40 * (1.0 - k), y), words[i], 30, Color(Ui.BRASS, k))
		y -= 40.0
	var ly := size.y * 0.5 + big.size.y * 0.62
	draw_line(Vector2(82, ly), Vector2(82 + 420 * clampf((age - 0.3) / 0.5, 0.0, 1.0), ly), Color(Ui.PAPER, 0.7), 2.0, true)
	Ui.ledger_frame(self, Ui.BRASS)
	Ui.text(self, Ui.TITLE, Vector2(82, size.y - 44), "CITY / DISTRICT RECORD", 16, Color(Ui.BRASS, k))
