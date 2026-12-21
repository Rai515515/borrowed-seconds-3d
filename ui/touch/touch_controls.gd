extends CanvasLayer
## T1 touch layer: floating joystick (left half), camera drag (right half), Attack / Dodge / Jump / Pause buttons.
## It only SENDS the existing input actions (move_*, attack, dodge, jump, pause); combat code is untouched.
##  - every finger is tracked by its own index (true multi-touch);
##  - a lifted finger, a cancelled touch, a menu opening, the app losing focus or the layer hiding releases everything;
##  - it shows on touch devices and hides as soon as a key or gamepad is used (and returns on the next touch).
## Sizes are in millimetres (converted with the screen dpi), never below 12 mm across.
const MIN_MM := 12.0
const STICK_MM := 11.0           # joystick radius
const DEAD := 0.18
const CAM_SENS := 0.0045         # radians per logical pixel dragged
const BTN_ATTACK := &"attack"
const BTN_DODGE := &"dodge"
const BTN_JUMP := &"jump"
const BTN_PAUSE := &"pause"

static var force: bool = false           # tests / `--touch` on a desktop
static var dpi_override: float = 0.0     # tests: pretend to be a phone

var player: Node
var shown: bool = false
var touch_mode: bool = false
var u: float = 10.0                      # logical pixels per millimetre
var rects: Dictionary = {}               # button id -> {c: Vector2, r: float}
var _fingers: Dictionary = {}            # finger index -> {role, id, last, origin}
var _held: Dictionary = {}               # action -> strength currently sent
var _taps: Array[StringName] = []        # actions to release next frame
var _stick_origin: Vector2 = Vector2.ZERO
var _stick_pos: Vector2 = Vector2.ZERO
var _stick_finger: int = -1
var canvas: Control

static func wanted() -> bool:
	return force or DisplayServer.is_touchscreen_available() or OS.get_cmdline_user_args().has("--touch")

static func attach(parent: Node, for_player: Node) -> Node:
	if not wanted():
		return null
	var t := (load("res://ui/touch/touch_controls.gd") as GDScript).new() as CanvasLayer
	t.name = "TouchControls"
	t.set("player", for_player)
	t.add_to_group("touch_controls")
	parent.add_child(t)
	return t

## Menus: on a touch device every Button is at least 56 px tall so a thumb can hit it.
static func fit(root: Node, min_h: float = 56.0) -> void:
	if not wanted():
		return
	for b in root.find_children("*", "Button", true, false):
		var bt := b as Button
		bt.custom_minimum_size.y = maxf(bt.custom_minimum_size.y, min_h)

# ---------- layout ----------
static func px_per_mm(vp: Vector2, win: Vector2i) -> float:
	var dpi := dpi_override if dpi_override > 0.0 else float(DisplayServer.screen_get_dpi())
	if dpi <= 0.0:
		dpi = 320.0
	var scale := float(win.y) / maxf(vp.y, 1.0)
	return clampf(dpi / 25.4 / maxf(scale, 0.01), 5.0, 14.0)

## Right-hand button layout for a W x H logical screen and `um` px per mm. `margin` = safe-area margin.
static func layout(w: float, h: float, um: float, margin: float, with_pause: bool = true) -> Dictionary:
	var ra := 9.0 * um       # attack radius (18 mm across)
	var rb := 7.0 * um       # dodge / jump radius (14 mm)
	var rp := 6.5 * um       # pause (13 mm)
	var gap := 1.4 * um
	var mb := maxf(margin * 0.6, 12.0)   # bottom edge needs less room than the sides in landscape
	var d := {}
	var attack := Vector2(w - margin - ra, h - mb - ra)
	d["attack"] = {"c": attack, "r": ra}
	d["jump"] = {"c": Vector2(attack.x, attack.y - ra - gap - rb), "r": rb}
	d["dodge"] = {"c": Vector2(attack.x - ra - gap - rb, attack.y - 9.0 * um), "r": rb}
	if with_pause:
		# top-right corner, left of the HUD style-rank block (which is 200 px wide, pinned to the right edge)
		d["pause"] = {"c": Vector2(w - 200.0 - gap - rp, maxf(margin * 0.6, 12.0) + rp), "r": rp}
	# the hub's context (Interact) button: a wide pill just above Jump
	var jc: Vector2 = d["jump"]["c"]
	var iw := 19.0 * um
	var ih := 8.0 * um
	d["interact"] = {"rect": Rect2(Vector2(jc.x + rb - iw, jc.y - rb - gap - ih), Vector2(iw, ih))}
	return d

func _safe_margin(vp: Vector2) -> float:
	var win := get_window().size
	var sa := DisplayServer.get_display_safe_area()
	var scr := DisplayServer.screen_get_size()
	var m := 24.0
	if sa.size.x > 0 and scr.x > 0:
		var k := vp.x / float(win.x)
		m = maxf(m, (float(scr.x) - float(sa.end.x)) * k)
		m = maxf(m, float(sa.position.x) * k)
	return m

func relayout() -> void:
	var vp := get_viewport().get_visible_rect().size
	u = px_per_mm(vp, get_window().size)
	var hub: bool = player != null and bool(player.get("hub_mode"))
	rects = layout(vp.x, vp.y, u, _safe_margin(vp), not hub)
	if canvas != null:
		canvas.queue_redraw()

# ---------- lifecycle ----------
func _ready() -> void:
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	touch_mode = force or DisplayServer.is_touchscreen_available() or OS.get_cmdline_user_args().has("--touch")
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_controls)
	add_child(canvas)
	get_viewport().size_changed.connect(relayout)
	relayout()
	_set_shown(false)

func _process(_d: float) -> void:
	for a in _taps:
		_send(a, false)
	_taps.clear()
	var want := touch_mode and not get_tree().paused and not _overlay_open()
	if want != shown:
		_set_shown(want)
	if shown and player != null and bool(player.get("hub_mode")) != (not rects.has("pause")):
		relayout()

func _overlay_open() -> bool:
	for h in get_tree().get_nodes_in_group("hud"):
		if h.has_method("overlays_open") and h.overlays_open():
			return true
	return false

func _set_shown(on: bool) -> void:
	shown = on
	canvas.visible = on
	if not on:
		release_all()
	canvas.queue_redraw()

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_PREDELETE:
			release_all()

# ---------- sending actions ----------
func _send(a: StringName, down: bool, strength: float = 1.0) -> void:
	var cur := float(_held.get(a, 0.0))
	if down:
		if absf(cur - strength) < 0.02 and cur > 0.0:
			return
		_held[a] = strength
	else:
		if cur <= 0.0 and not _held.has(a):
			return
		_held.erase(a)
	var ev := InputEventAction.new()
	ev.action = a
	ev.pressed = down
	ev.strength = strength if down else 0.0
	Input.parse_input_event(ev)

func release_all() -> void:
	for a in _held.keys():
		_send(a, false)
	_held.clear()
	_fingers.clear()
	_stick_finger = -1
	_stick_pos = _stick_origin
	for a in _taps:
		_send(a, false)
	_taps.clear()
	if canvas != null:
		canvas.queue_redraw()

func _set_move(v: Vector2) -> void:
	# v: x right, y down (screen). Actions: right/left on x, back/forward on y.
	_send(&"move_right", v.x > 0.0, absf(v.x))
	_send(&"move_left", v.x < 0.0, absf(v.x))
	_send(&"move_back", v.y > 0.0, absf(v.y))
	_send(&"move_forward", v.y < 0.0, absf(v.y))

# ---------- touch handling ----------
func _button_at(p: Vector2) -> StringName:
	for id in [&"attack", &"dodge", &"jump", &"pause"]:
		if rects.has(id):
			var r: Dictionary = rects[id]
			if p.distance_to(r["c"]) <= float(r["r"]) * 1.12:
				return id
	return &""

func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		if event is InputEventKey and (event as InputEventKey).echo:
			return
		if touch_mode and not force:
			touch_mode = false
			_set_shown(false)
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if not touch_mode:
			touch_mode = true
		if not shown:
			return
		if st.canceled:
			_finger_up(st.index)
		elif st.pressed:
			_finger_down(st.index, st.position)
		else:
			_finger_up(st.index)
	elif event is InputEventScreenDrag and shown:
		var sd := event as InputEventScreenDrag
		_finger_drag(sd.index, sd.position, sd.relative)

func _finger_down(i: int, p: Vector2) -> void:
	var vp := get_viewport().get_visible_rect().size
	var id := _button_at(p)
	if id != &"":
		_fingers[i] = {"role": "btn", "id": id}
		if id == BTN_PAUSE:
			_send(BTN_PAUSE, true)
			_taps.append(BTN_PAUSE)
		else:
			_send(id, true)
		canvas.queue_redraw()
	elif rects.has("interact") and (rects["interact"]["rect"] as Rect2).grow(6.0).has_point(p):
		_fingers[i] = {"role": "ui"}   # the hub's Interact button owns this finger
	elif p.x < vp.x * 0.5 and _stick_finger == -1:
		_stick_finger = i
		_stick_origin = p
		_stick_pos = p
		_fingers[i] = {"role": "stick"}
		canvas.queue_redraw()
	else:
		_fingers[i] = {"role": "cam"}

func _finger_drag(i: int, p: Vector2, rel: Vector2) -> void:
	if not _fingers.has(i):
		return
	match String(_fingers[i]["role"]):
		"stick":
			var maxr := STICK_MM * u
			var off := p - _stick_origin
			if off.length() > maxr:
				_stick_origin += off.normalized() * (off.length() - maxr)   # base follows the thumb
				off = p - _stick_origin
			_stick_pos = p
			var v := off / maxr
			if v.length() < DEAD:
				v = Vector2.ZERO
			else:
				v = v.normalized() * clampf((v.length() - DEAD) / (1.0 - DEAD), 0.0, 1.0)
			_set_move(v)
			canvas.queue_redraw()
		"cam":
			var rig := get_tree().get_first_node_in_group("camera_rig")
			if rig != null and rig.has_method("touch_orbit"):
				rig.touch_orbit(rel * CAM_SENS)

func _finger_up(i: int) -> void:
	if not _fingers.has(i):
		return
	var f: Dictionary = _fingers[i]
	_fingers.erase(i)
	match String(f["role"]):
		"btn":
			if f["id"] != BTN_PAUSE:
				_send(f["id"], false)
		"stick":
			_stick_finger = -1
			_set_move(Vector2.ZERO)
	canvas.queue_redraw()

func is_pressed(id: StringName) -> bool:
	for f in _fingers.values():
		if f["role"] == "btn" and f["id"] == id:
			return true
	return false

# ---------- drawing ----------
func _draw_controls() -> void:
	if not shown:
		return
	var font := ThemeDB.fallback_font
	for id in [&"attack", &"dodge", &"jump", &"pause"]:
		if not rects.has(id):
			continue
		var r: Dictionary = rects[id]
		var c: Vector2 = r["c"]
		var rad: float = r["r"]
		var down := is_pressed(id)
		canvas.draw_circle(c, rad, Color(0.1, 0.8, 1.0, 0.42) if down else Color(0.03, 0.06, 0.14, 0.38))
		canvas.draw_arc(c, rad - 2.0, 0.0, TAU, 48, Color(0.3, 0.95, 1.0, 0.75), 3.0)
		var label := {"attack": "ATTACK", "dodge": "DODGE", "jump": "JUMP", "pause": "II"}[id] as String
		var fs := int(rad * (0.36 if id == &"attack" else 0.30)) if id != &"pause" else int(rad * 0.7)
		var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		canvas.draw_string(font, c + Vector2(-tw * 0.5, fs * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.9))
	if _stick_finger != -1:
		canvas.draw_circle(_stick_origin, STICK_MM * u, Color(0.03, 0.06, 0.14, 0.30))
		canvas.draw_arc(_stick_origin, STICK_MM * u, 0.0, TAU, 48, Color(0.3, 0.95, 1.0, 0.6), 3.0)
		var off := (_stick_pos - _stick_origin).limit_length(STICK_MM * u)
		canvas.draw_circle(_stick_origin + off, 5.0 * u, Color(0.3, 0.95, 1.0, 0.55))
