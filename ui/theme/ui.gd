class_name Ui
extends RefCounted
## One look for every screen. The city runs on loans and clocks, so menus are pawn tickets, results are receipts and
## your seconds are a dial. Typography: Oxanium for clockwork displays, Space Grotesk for readable controls and dialogue.
const TEXT: FontFile = preload("res://assets/fonts/SpaceGrotesk-500.ttf")
const TITLE: FontFile = preload("res://assets/fonts/Oxanium-600.ttf")
const SEAL: Texture2D = preload("res://assets/ui/seal.png")
const GUILLOCHE: Texture2D = preload("res://assets/ui/guilloche.png")
const PAPER_TEX: Texture2D = preload("res://assets/ui/paper.png")
const INK := Color(0.050, 0.040, 0.085)        # night
const INK2 := Color(0.105, 0.085, 0.150)
const STEEL := Color(0.20, 0.18, 0.27) # blackened clockwork
const GLITCH := Color(0.86, 0.42, 1.0) # debt distortion, distinct from ordinary red debt
const PAPER := Color(0.935, 0.885, 0.775)      # ticket paper: all reading text
const DIM := Color(0.66, 0.62, 0.62)
const BRASS := Color(0.93, 0.70, 0.30)         # money, what to do next
const TIME := Color(0.30, 0.90, 0.97)          # seconds
const DEBT := Color(1.0, 0.27, 0.40)           # what you owe
const LIFE := Color(0.58, 0.93, 0.62)
const VOICE := {"MARA": TIME, "ITO": BRASS, "WEN": BRASS, "NILO": BRASS, "COLLECTOR": Color(1.0, 0.48, 0.32), "ORIN": Color(1.0, 0.62, 0.45),
	"DEXTER": Color(0.94, 0.95, 1.0), "YOUNG DEXTER": Color(0.94, 0.95, 1.0), "REGENT": Color(1.0, 0.36, 0.36), "FRANK": Color(1.0, 0.72, 0.52),
	"CITY BROADCAST": Color(1.0, 0.36, 0.36), "TOWER SYSTEM": Color(0.80, 0.62, 1.0), "MOTHER": Color(1.0, 0.86, 0.62), "YOUNG MARA": Color(0.55, 0.92, 1.0), "PIP": Color(0.75, 1.0, 0.35),
	"ORU": Color(1.0, 0.66, 0.30), "HARBOURMASTER": Color(0.55, 0.75, 1.0), "FOREMAN": Color(1.0, 0.42, 0.30), "ILSE": Color(0.62, 0.92, 0.70),
	"MARROW": Color(0.70, 0.82, 0.92), "TANSY": Color(1.0, 0.58, 0.77), "THE GIRL": Color(0.80, 0.84, 1.0)}
static var _done: bool = false

## Puts the box shapes in the project theme (which already holds the font). Called once by the Save autoload.
static func install() -> void:
	var th := ThemeDB.get_project_theme()
	if _done or th == null:
		return
	_done = true
	var K := TicketBox.Kind.SLANT
	var pad := Vector2(18, 7)
	# Buttons read as stamped ledger controls, not stock widgets.
	th.set_stylebox("normal", "Button", TicketBox.make(K, Color(INK2, 0.97), Color(BRASS, 0.34), Color(BRASS, 0.58), pad))
	th.set_stylebox("hover", "Button", TicketBox.make(K, PAPER, BRASS, TIME, pad))
	th.set_stylebox("focus", "Button", TicketBox.make(K, PAPER, BRASS, TIME, pad))
	th.set_stylebox("pressed", "Button", TicketBox.make(K, BRASS, Color.TRANSPARENT, PAPER, pad))
	th.set_stylebox("disabled", "Button", TicketBox.make(K, Color(INK2, 0.68), Color(PAPER, 0.19), Color(STEEL, 0.65), pad))
	for c in [["font_color", PAPER], ["font_hover_color", INK], ["font_focus_color", INK], ["font_pressed_color", INK], ["font_hover_pressed_color", INK], ["font_disabled_color", Color(PAPER, 0.38)]]:
		th.set_color(c[0], "Button", c[1])
	th.set_color("font_color", "Label", PAPER)
	th.set_color("font_disabled_color", "Label", DIM)
	th.set_constant("separation", "HBoxContainer", 10)
	th.set_constant("separation", "VBoxContainer", 6)
	th.set_stylebox("panel", "PanelContainer", ticket(BRASS))
	var track := StyleBoxFlat.new()
	track.bg_color = Color(PAPER, 0.22)
	track.set_corner_radius_all(5)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	th.set_stylebox("slider", "HSlider", track)
	var run := track.duplicate() as StyleBoxFlat
	run.bg_color = BRASS
	th.set_stylebox("grabber_area", "HSlider", run)
	th.set_stylebox("grabber_area_highlight", "HSlider", run)

static func ticket(accent: Color) -> TicketBox:
	var b := TicketBox.make(TicketBox.Kind.TICKET, Color(INK, 0.97), Color(accent, 0.55), accent, Vector2(30, 0))
	b.content_margin_top = 28
	b.content_margin_bottom = 20
	b.shadow = 7.0
	b.print_tex = GUILLOCHE
	b.print_col = Color(accent, 0.25)
	b.etched = true
	b.print_px = 760.0
	return b

static func receipt() -> TicketBox:
	var b := TicketBox.make(TicketBox.Kind.RECEIPT, PAPER, Color.TRANSPARENT, Color.TRANSPARENT, Vector2(26, 20))
	b.shadow = 7.0
	b.print_tex = PAPER_TEX
	b.etched = true
	return b

static func bar(fill_c: Color, back: bool) -> TicketBox:
	var b := TicketBox.make(TicketBox.Kind.SLANT, Color(INK, 0.80) if back else fill_c, Color(PAPER, 0.55) if back else Color.TRANSPARENT)
	b.line_w = 1.0
	b.corner_radius = 20.0
	return b

## Speech: a dark slip with the speaker's colour down the side.
static func slip() -> TicketBox:
	var b := TicketBox.make(TicketBox.Kind.SLANT, Color(INK, 0.95), Color(TIME, 0.28), TIME, Vector2(24, 11))
	return b

## A line that has to be read over bright neon: dark plate, coloured edge.
static func plate(l: Label, accent: Color) -> void:
	var b := TicketBox.make(TicketBox.Kind.SLANT, Color(INK, 0.90), Color(accent, 0.24), accent, Vector2(16, 5))
	b.etched = true
	b.content_margin_right = 16
	b.max_lean = 16.0
	b.accent_w = 4.0
	l.add_theme_stylebox_override("normal", b)

## Buttons that lie on paper are printed in ink.
static func on_paper(b: Button) -> void:
	for st in [["normal", INK2], ["focus", INK], ["hover", INK], ["pressed", DEBT]]:
		b.add_theme_stylebox_override(st[0], TicketBox.make(TicketBox.Kind.SLANT, st[1], Color.TRANSPARENT, BRASS, Vector2(18, 7)))
	for c in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, PAPER)

## Fills a speech slip: [photo, name, words].
static func speech(panel: PanelContainer) -> Array:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	panel.add_child(h)
	var ph := SpeakerPhoto.new()
	ph.custom_minimum_size = Vector2(84, 84)
	ph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ph)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var nm := label("", 16, PAPER, true, 6)
	v.add_child(nm)
	var words := label("", 20, PAPER, false, 6)
	words.custom_minimum_size = Vector2(590, 0)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(words)
	return [ph, nm, words]

static func voice(who: String) -> Color:
	return VOICE.get(who, PAPER)

static func label(text: String, size: int, col: Color = PAPER, title: bool = false, outline: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	style(l, size, col, title, outline)
	return l

static func style(l: Control, size: int, col: Color = PAPER, title: bool = false, outline: int = 0) -> void:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if title:
		l.add_theme_font_override("font", TITLE)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Color(INK, 0.92))

## A screen over the game: darkened street, one ticket in the middle. Returns the column to fill.
static func modal(layer: CanvasLayer, panel: PanelContainer, accent: Color, min_size: Vector2, gap: int = 10) -> VBoxContainer:
	var shade := ColorRect.new()
	shade.color = Color(INK, 0.76)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shade)
	# Peripheral registration marks. No extra full-screen shader or input interception.
	shade.draw.connect(func() -> void: ledger_frame(shade, accent))
	shade.resized.connect(shade.queue_redraw)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = min_size
	panel.add_theme_stylebox_override("panel", ticket(accent))
	layer.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	panel.add_child(v)
	arrive(panel, shade)
	return v

## The terminal opens with a restrained scale-and-fade transition.
static func arrive(panel: Control, shade: Control = null) -> void:
	panel.modulate.a = 0.0
	var tw := panel.create_tween().set_parallel(true)
	tw.tween_method(func(k: float) -> void:
		panel.pivot_offset = panel.size * 0.5
		panel.scale = Vector2.ONE * lerpf(0.97, 1.0, k)
		panel.rotation = 0.0
		panel.modulate.a = minf(k * 2.0, 1.0), 0.0, 1.0, 0.20).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	if shade != null:
		shade.modulate.a = 0.0
		tw.tween_property(shade, "modulate:a", 1.0, 0.15)
	Sfx.play(panel, "tick")

static var _photos: Dictionary = {}
static var _pictures: Dictionary = {}

## Duet's pictures for what you can buy ("vitality", "coffee"...) and pick up ("rush"); a small seal for the rest.
static func picture(id: String) -> Texture2D:
	if not _pictures.has(id):                # kept, or a picture drawn only once is freed before the screen shows it
		_pictures[id] = SEAL
		for kind in ["attr", "move", "item", "pow"]:
			var path := "res://assets/ui/icons/%s_%s.png" % [kind, id]
			if ResourceLoader.exists(path):
				_pictures[id] = load(path)
	return _pictures[id]

## Ticket photo of a speaker, or null. Mara is a voice with a stolen face until you meet her in Winder's Row.
static func photo(who: String) -> Texture2D:
	var f := who.to_lower().replace(" ", "_").replace("-", "_")
	f = {"dexter": "dex", "young_mara": "the_girl"}.get(f, f)
	if f == "mara" and Save.model.talked("arrived_row"):
		f = "mara_real"
	if not _photos.has(f):
		var path := "res://assets/ui/portraits/%s.png" % f
		_photos[f] = load(path) if f != "" and ResourceLoader.exists(path) else null
	return _photos[f]

## A chip: the six-sided coin of the city.
static func chip(c: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	var p := PackedVector2Array()
	for i in 6:
		p.append(at + Vector2.from_angle(TAU * i / 6.0) * r)
	c.draw_colored_polygon(p, col)
	c.draw_line(at, at + Vector2(0.5, -0.866) * r * 0.62, INK, maxf(r * 0.24, 1.5), true)
	c.draw_line(at, at + Vector2(0, 1) * r * 0.36, INK, maxf(r * 0.24, 1.5), true)

static func text(c: CanvasItem, f: Font, at: Vector2, s: String, size: int, col: Color, align: int = 0) -> float:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	c.draw_string(f, at - Vector2(w * 0.5 * align, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
	return w

## Fit a custom-drawn label to a fixed column. Return full text if it fits,
## otherwise shrink before eliding. The three dots are in the game's own font.
static func fit_line(f: Font, words: String, width: float, preferred: int, minimum: int = 14) -> Array:
	var fs := preferred
	while fs > minimum and f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
		fs -= 1
	if f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= width:
		return [words, fs]
	var dots := "..."
	if f.get_string_size(dots, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
		return ["", fs]
	var clipped := words
	while not clipped.is_empty() and f.get_string_size(clipped + dots, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
		clipped = clipped.left(clipped.length() - 1)
	return [clipped.strip_edges() + dots, fs]

## Blackened-brass registration brackets used by terminal and cinematic
## surfaces. The center is deliberately clear so artwork and text can breathe.
static func ledger_frame(c: Control, accent: Color, inset: float = 17.0) -> void:
	var sz := c.size
	if sz.x < 72 or sz.y < 72:
		return
	var edge := Color(accent, 0.38)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var at := Vector2(inset if sx < 0.0 else sz.x - inset, inset if sy < 0.0 else sz.y - inset)
			var d := Vector2(-sx, -sy)
			var corner := PackedVector2Array([at + Vector2(d.x * 30, 0), at + Vector2(d.x * 13, 0)])
			for i in range(1, 9):
				var a := i * PI / 16.0
				corner.append(at + Vector2(d.x * 13.0 * (1.0 - sin(a)), d.y * 13.0 * (1.0 - cos(a))))
			corner.append(at + Vector2(0, d.y * 30))
			c.draw_polyline(corner, edge, 1.5, true)
			c.draw_line(at + Vector2(d.x * 5, d.y * 5), at + Vector2(d.x * 13, d.y * 5), accent, 2.0, true)
