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

## Button names in story text: {GUN} {BORROW} {HEAVY} {SWITCH} become what is really on the phone or the keyboard.
const KEYS := {"{GUN}": ["GUN", "K"], "{BORROW}": ["hold BORROW", "hold E"], "{HEAVY}": ["hold ATTACK", "hold J"], "{SWITCH}": ["SWITCH", "R"]}

static func with_keys(s: String) -> String:
	if not s.contains("{"):
		return s
	var touch: bool = (load("res://ui/touch/touch_controls.gd") as GDScript).wanted()
	for k in KEYS:
		s = s.replace(k, KEYS[k][0 if touch else 1])
	return s.left(1).to_upper() + s.substr(1)
