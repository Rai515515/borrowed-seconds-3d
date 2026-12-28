class_name TouchSettings
extends RefCounted
## One place for every touch-control number (BATCH 2 P1.1).
## Defaults give the T1 behaviour. Static values are what the touch layer reads at runtime.

## Layout numbers that the player does not tune.
const MIN_MM := 12.0               # smallest button across, in millimetres
const ATTACK_R := 7.8              # attack radius, mm
const SMALL_R := 6.5               # dodge / jump radius, mm
const PAUSE_R := 6.2               # pause radius, mm
const GAP := 0.85                   # gap between buttons, mm
const INTERACT_W := 19.0           # hub Interact pill, mm
const INTERACT_H := 8.0
const MARGIN_PX := 24.0            # safe-area fallback margin, logical px
const BOTTOM_MIN_PX := 12.0        # smallest bottom margin, logical px
const PAUSE_HUD_W := 200.0         # HUD style-rank block width (pause sits left of it)
const HIT_SLOP := 1.12             # finger radius multiplier in _button_at
const MENU_MIN_H := 56.0           # tap target height for menu buttons, px
const FALLBACK_DPI := 320.0
const DPI_MIN := 5.0
const DPI_MAX := 14.0
const DIM := 0.35                  # alpha multiplier for a button whose move is not available
## Opacity of the drawn controls (alphas at opacity = 1.0), all multiplied by `opacity`.
const ALPHA := {
	"btn_fill_down": 0.42, "btn_fill_up": 0.38, "btn_arc": 0.75, "btn_label": 0.90,
	"stick_base": 0.30, "stick_arc": 0.60, "stick_knob": 0.55,
}
const COLOR_BTN_DOWN := Color(0.93, 0.70, 0.30)
const COLOR_BTN_UP := Color(0.050, 0.040, 0.085)
const COLOR_ARC := Color(0.935, 0.885, 0.775)
const COLOR_LABEL := Color(1, 1, 1)

## Tunable values (the pause menu sliders) and their legal ranges.
const DEFAULTS := {
	"button_scale": 1.0,      # multiplies attack / dodge / jump / pause / Interact sizes
	"opacity": 0.72,           # multiplies every drawn alpha
	"stick_mm": 11.0,         # floating joystick radius, mm
	"dead_zone": 0.18,        # stick fraction ignored around the centre
	"cam_sens": 0.0045,       # camera drag, radians per logical pixel
}
const LIMITS := {
	"button_scale": [0.72, 1.08],
	"opacity": [0.25, 1.0],
	"stick_mm": [8.0, 14.0],
	"dead_zone": [0.05, 0.35],
	"cam_sens": [0.002, 0.009],
}

static var button_scale: float = 1.0
static var opacity: float = 0.72
static var stick_mm: float = 11.0
static var dead_zone: float = 0.18
static var cam_sens: float = 0.0045
static var compact_controls: bool = true
static var aim_assist: bool = true

static func aim_assist_enabled() -> bool:
	return aim_assist

static func reset() -> void:
	button_scale = float(DEFAULTS["button_scale"])
	opacity = float(DEFAULTS["opacity"])
	stick_mm = float(DEFAULTS["stick_mm"])
	dead_zone = float(DEFAULTS["dead_zone"])
	cam_sens = float(DEFAULTS["cam_sens"])
	compact_controls = true
	aim_assist = true

## Set one value, clamped to its legal range.
static func set_value(key: String, v: float) -> float:
	if not LIMITS.has(key):
		return 0.0
	var r: Array = LIMITS[key]
	var c := clampf(v, float(r[0]), float(r[1]))
	match key:
		"button_scale": button_scale = c
		"opacity": opacity = c
		"stick_mm": stick_mm = c
		"dead_zone": dead_zone = c
		"cam_sens": cam_sens = c
	return c

static func get_value(key: String) -> float:
	match key:
		"button_scale": return button_scale
		"opacity": return opacity
		"stick_mm": return stick_mm
		"dead_zone": return dead_zone
		"cam_sens": return cam_sens
	return 0.0

static func to_dict() -> Dictionary:
	return {"button_scale": button_scale, "opacity": opacity, "stick_mm": stick_mm,
		"dead_zone": dead_zone, "cam_sens": cam_sens,
		"compact_controls": compact_controls, "aim_assist": aim_assist}

## Restore values from a saved dictionary; missing keys keep their defaults.
static func from_dict(d: Dictionary) -> void:
	reset()
	for k in DEFAULTS:
		if d.has(k):
			set_value(k, float(d[k]))
	compact_controls = bool(d.get("compact_controls", true))
	aim_assist = bool(d.get("aim_assist", true))
