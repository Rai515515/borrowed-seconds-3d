class_name DebtScreen
extends Control
## 256x384 screen texture for the Debt clock tower (Draft 3 H11): SECONDS / DEBT / CHIPS / best rank.
## Style follows hub_display_placeholder.png; Debt > 0 makes the whole screen flicker magenta.
const BG := Color8(4, 10, 20)
const CYAN := Color8(0, 230, 255)
const MAGENTA := Color8(255, 40, 160)
const AMBER := Color8(255, 170, 40)
const WHITE := Color(1, 1, 1)
var sec_value: Label
var debt_value: Label
var chips_label: Label
var rank_label: Label
var _flicker_t: float = 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(256, 384)
	size = Vector2(256, 384)
	sec_value = _label(58, 52, 54, WHITE)
	debt_value = _label(164, 52, 54, WHITE)
	chips_label = _label(240, 30, 28, AMBER)
	rank_label = _label(288, 28, 22, CYAN)
	_label(28, 30, 26, CYAN).text = "SECONDS"
	_label(134, 30, 26, MAGENTA).text = "DEBT"
	_refresh()

func _label(y: float, h: float, font: int, col: Color) -> Label:
	var l := Label.new()
	l.position = Vector2(8, y)
	l.size = Vector2(240, h)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", col)
	add_child(l)
	return l

func _draw() -> void:
	draw_rect(Rect2(0, 0, 256, 384), CYAN)
	draw_rect(Rect2(6, 6, 244, 372), BG)

func _best_rank() -> String:
	var best := ""
	for k in Save.model.best_rank:
		var r := String(Save.model.best_rank[k])
		if best == "" or StyleMeter.RANKS.find(r) > StyleMeter.RANKS.find(best):
			best = r
	return best

func _refresh() -> void:
	if sec_value == null:
		return
	sec_value.text = "%.1f" % TimeDebt.seconds
	debt_value.text = "%.1f" % TimeDebt.debt
	chips_label.text = "CHIPS  %d" % Save.model.chips
	var r := _best_rank()
	rank_label.text = "BEST RANK  %s" % (r if r != "" else "-")

func _process(delta: float) -> void:
	_refresh()
	if TimeDebt.debt > 0.001:
		_flicker_t += delta
		modulate = WHITE.lerp(Color(1.0, 0.25, 0.75), 0.55 + 0.45 * absf(sin(_flicker_t * 14.0)))
	else:
		_flicker_t = 0.0
		modulate = WHITE
