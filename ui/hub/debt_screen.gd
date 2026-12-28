class_name DebtScreen
extends Control
## 256x384 screen texture for the Debt clock tower (Draft 3 H11): SECONDS / DEBT / CHIPS / best rank.
## Style follows hub_display_placeholder.png; Debt > 0 makes the whole screen flicker magenta.
const BG := Ui.INK
const CYAN := Ui.TIME
const MAGENTA := Ui.DEBT
const AMBER := Ui.BRASS
const WHITE := Color(1, 1, 1)
var sec_value: Label
var debt_value: Label
var chips_label: Label
var rank_label: Label
var _flicker_t: float = 0.0
var _last_sig: String = ""
var _last_mod: Color = Color(-1, -1, -1)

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
	l.add_theme_font_override("font", Ui.TITLE)
	l.add_theme_font_size_override("font_size", int(font * 0.9))
	l.add_theme_color_override("font_color", col)
	add_child(l)
	return l

func _draw() -> void:
	draw_rect(Rect2(0, 0, 256, 384), AMBER)
	draw_rect(Rect2(5, 5, 246, 374), BG)
	draw_rect(Rect2(10, 10, 236, 364), Color(CYAN, 0.45), false, 1.0)
	Ui.text(self, Ui.TITLE, Vector2(128, 21), "TOWER / LEDGER", 13, AMBER, 1)
	for y in [118, 226, 278, 332]:
		draw_line(Vector2(24, y), Vector2(232, y), Color(AMBER, 0.38), 1.0)
	for i in 19:
		draw_rect(Rect2(24 + i * 11.0, 346, 3 if i % 3 == 0 else 1, 16), Color(CYAN, 0.65))
	Ui.ledger_frame(self, AMBER, 14)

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
	rank_label.text = Standing.job(r) if r != "" else "NO RECORD"
	# Render the viewport only when something changed (or flickers): idle tower = 0 extra draw calls.
	var sig := sec_value.text + "|" + debt_value.text + "|" + chips_label.text + "|" + rank_label.text
	if sig == _last_sig and _last_mod.is_equal_approx(modulate):
		return
	_last_sig = sig
	_last_mod = modulate
	var vp := get_parent() as SubViewport
	if vp != null and vp.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE

func _process(delta: float) -> void:
	if TimeDebt.debt > 0.001:
		_flicker_t += delta
		modulate = WHITE.lerp(Color(1.0, 0.48, 0.66), 0.35 + 0.12 * sin(_flicker_t * 2.0))
	else:
		_flicker_t = 0.0
		modulate = WHITE
	_refresh()
