class_name StoryData
extends Resource
## All story text of a mission: beat id -> lines [speaker, line]; objectives: beat id -> text.
## PROVISIONAL: Rahul decides the story later. Edit the .tres, no code changes needed.
@export var provisional: bool = true
@export var lines: Dictionary = {}
@export var objectives: Dictionary = {}
@export var title: String = ""             # mission name
## The memory this mission gives back: a MemoryPlayer scene and the lines spoken over it. Empty = none.
@export_file("*.tscn") var memory_scene: String = ""
@export var memory_lines: Array = []
@export var texts: Dictionary = {}         # one-off story strings (banners, names, panels): id -> text

## Button names in story text: {ATTACK} {DODGE} {GUN} {BORROW} {HEAVY} {SWITCH} become what is really on the phone or the keyboard.
const KEYS := {"{ATTACK}": ["tap ATTACK", "press J"], "{DODGE}": ["DODGE", "Shift"], "{GUN}": ["GUN", "K"], "{BORROW}": ["hold BORROW", "hold E"], "{HEAVY}": ["hold ATTACK", "hold J"], "{SWITCH}": ["SWITCH", "R"]}

## On a phone the bottom of the screen belongs to the thumbs, so spoken lines take the banner's
## place at the top (the HUD holds a line back while a banner is up).
static func place_subtitle(panel: Control, text: Label) -> void:
	if not (load("res://ui/touch/touch_controls.gd") as GDScript).wanted():
		return
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.grow_vertical = Control.GROW_DIRECTION_END
	panel.offset_left = -290
	panel.offset_right = 370
	panel.offset_top = 104
	panel.offset_bottom = 104
	text.custom_minimum_size.x = 548
	text.add_theme_font_size_override("font_size", 18)
	(panel.get_theme_stylebox("panel") as StyleBox).set_content_margin_all(6)
	(panel.get_theme_stylebox("panel") as StyleBox).content_margin_left = 18

static func with_keys(s: String) -> String:
	if not s.contains("{"):
		return s
	s = s.replace("{FALLS}", str(Save.model.falls)).replace("{BORROWED}", str(int(round(Save.model.borrowed_total()))))
	var touch: bool = (load("res://ui/touch/touch_controls.gd") as GDScript).wanted()
	for k in KEYS:
		s = s.replace(k, KEYS[k][0 if touch else 1])
	return s.left(1).to_upper() + s.substr(1)
