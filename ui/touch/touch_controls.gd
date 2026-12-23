extends CanvasLayer
## Touch layer: floating joystick (left half), camera drag (right half), Attack / Dodge / Jump / Pause / Gun / Lock / Borrow / Heal buttons.
## Borrow and Heal are holds (finger down = action held). A button dims while its move is not available.
## It only SENDS the existing input actions (move_*, attack, dodge, jump, pause, gun, lock_on, borrow, heal); combat code is untouched.
##  - every finger is tracked by its own index (true multi-touch);
##  - a lifted finger, a cancelled touch, a menu opening, the app losing focus or the layer hiding releases everything;
##  - it shows on touch devices and hides as soon as a key or gamepad is used (and returns on the next touch).
## Sizes are in millimetres (converted with the screen dpi), never below 12 mm across.
## Every layout / feel number lives in data/touch/touch_settings.gd (TouchSettings).
const TS := preload("res://data/touch/touch_settings.gd")
const BTN_ATTACK := &"attack"
const BTN_DODGE := &"dodge"
const BTN_JUMP := &"jump"
const BTN_PAUSE := &"pause"
const BTN_GUN := &"gun"
const BTN_LOCK := &"lock_on"
const BTN_BORROW := &"borrow"
const BTN_HEAL := &"heal"
const BTN_SWITCH := &"weapon_switch"   # only once the Debt Gauntlets are owned
const BUTTONS: Array[StringName] = [BTN_ATTACK, BTN_DODGE, BTN_JUMP, BTN_PAUSE, BTN_GUN, BTN_LOCK, BTN_BORROW, BTN_HEAL, BTN_SWITCH]
const LABELS := {&"attack": "ATTACK", &"dodge": "DODGE", &"jump": "JUMP", &"pause": "II", &"gun": "GUN", &"lock_on": "LOCK",
	&"borrow": "BORROW", &"heal": "HEAL", &"weapon_switch": "SWITCH"}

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
var _dimmed: Array[StringName] = []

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
static func fit(root: Node, min_h: float = -1.0) -> void:
	if min_h < 0.0:
		min_h = TS.MENU_MIN_H
	if not wanted():
		return
	for b in root.find_children("*", "Button", true, false):
		var bt := b as Button
		bt.custom_minimum_size.y = maxf(bt.custom_minimum_size.y, min_h)

# ---------- layout ----------
static func px_per_mm(vp: Vector2, win: Vector2i) -> float:
	var dpi := dpi_override if dpi_override > 0.0 else float(DisplayServer.screen_get_dpi())
	if dpi <= 0.0:
		dpi = TS.FALLBACK_DPI
	var scale := float(win.y) / maxf(vp.y, 1.0)
	return clampf(dpi / 25.4 / maxf(scale, 0.01), TS.DPI_MIN, TS.DPI_MAX)

## Right-hand button layout for a W x H logical screen and `um` px per mm. `margin` = safe-area margin.
static func layout(w: float, h: float, um: float, margin: float, with_pause: bool = true) -> Dictionary:
	var bs: float = TS.button_scale
	var ra := TS.ATTACK_R * bs * um       # attack radius (18 mm across at scale 1)
	var rb := TS.SMALL_R * bs * um        # dodge / jump radius (14 mm)
	var rp := TS.PAUSE_R * bs * um        # pause (13 mm)
	var gap := TS.GAP * um
	var mb := maxf(margin * 0.6, TS.BOTTOM_MIN_PX)   # bottom edge needs less room than the sides in landscape
	var d := {}
	var attack := Vector2(w - margin - ra, h - mb - ra)
	var jy := attack.y - ra - gap - rb
	var dx := attack.x - ra - gap - rb
	var dy := attack.y - TS.ATTACK_R * bs * um
	d["attack"] = {"c": attack, "r": ra}
	d["jump"] = {"c": Vector2(attack.x, jy), "r": rb}
	d["dodge"] = {"c": Vector2(dx, dy), "r": rb}
	d["lock_on"] = {"c": Vector2(dx - (2.0 * rb + gap), dy), "r": rb}           # left of Dodge
	d["gun"] = {"c": Vector2(dx - 2.0 * (2.0 * rb + gap), dy), "r": rb}        # left of Lock
	if with_pause:
		# top-right corner, left of the HUD style-rank block (which is 200 px wide, pinned to the right edge)
		d["pause"] = {"c": Vector2(w - TS.PAUSE_HUD_W - gap - rp, maxf(margin * 0.6, TS.BOTTOM_MIN_PX) + rp), "r": rp}
		# combat only (no pause = hub): a second row above Lock and Gun, clear of the Interact pill
		var row2 := dy - (2.0 * rb + gap)
		d["weapon_switch"] = {"c": Vector2(dx, row2), "r": rb}
		d["borrow"] = {"c": Vector2(d["lock_on"]["c"].x, row2), "r": rb}
		d["heal"] = {"c": Vector2(d["gun"]["c"].x, row2), "r": rb}
	# the hub's context (Interact) button: a wide pill just above Jump
	var jc: Vector2 = d["jump"]["c"]
	var iw := TS.INTERACT_W * bs * um
	var ih := TS.INTERACT_H * bs * um
	d["interact"] = {"rect": Rect2(Vector2(jc.x + rb - iw, jc.y - rb - gap - ih), Vector2(iw, ih))}
	return d

func _safe_margin(vp: Vector2) -> float:
	var win := get_window().size
	var sa := DisplayServer.get_display_safe_area()
	var scr := DisplayServer.screen_get_size()
	var m := TS.MARGIN_PX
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
	if not _has_second_weapon():
		rects.erase("weapon_switch")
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
	if shown and rects.has("pause") and rects.has("weapon_switch") != _has_second_weapon():
		relayout()
	if shown:
		var dim := _unavailable()
		if dim != _dimmed:
			_dimmed = dim
			canvas.queue_redraw()

## Buttons whose move cannot be done right now, from state the player already exposes.
func _unavailable() -> Array[StringName]:
	var out: Array[StringName] = []
	var p := player as Player
	if p == null or p.hub_mode:
		return out
	if not p.can_dodge():
		out.append(BTN_DODGE)
	if not p.is_on_floor() and p.air_jumps_left <= 0:
		out.append(BTN_JUMP)
	if p.fire_cd > Player.TICK_INTERVAL:    # reloading
		out.append(BTN_GUN)
	if not (TimeDebt.no_drain or TimeDebt.can_spend(0.05)):
		out.append(BTN_BORROW)
	if p.health.current >= p.health.max_health or not TimeDebt.can_spend(Player.HEAL_COST):
		out.append(BTN_HEAL)
	return out

func _has_second_weapon() -> bool:
	return Save.model.owns("gauntlets")

func is_dimmed(id: StringName) -> bool:
	return _dimmed.has(id)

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
	for id in BUTTONS:
		if rects.has(id):
			var r: Dictionary = rects[id]
			if p.distance_to(r["c"]) <= float(r["r"]) * TS.HIT_SLOP:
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
			var maxr := TS.stick_mm * u
			var off := p - _stick_origin
			if off.length() > maxr:
				_stick_origin += off.normalized() * (off.length() - maxr)   # base follows the thumb
				off = p - _stick_origin
			_stick_pos = p
			var v := off / maxr
			var dead: float = TS.dead_zone
			if v.length() < dead:
				v = Vector2.ZERO
			else:
				v = v.normalized() * clampf((v.length() - dead) / (1.0 - dead), 0.0, 1.0)
			_set_move(v)
			canvas.queue_redraw()
		"cam":
			var rig := get_tree().get_first_node_in_group("camera_rig")
			if rig != null and rig.has_method("touch_orbit"):
				rig.touch_orbit(rel * TS.cam_sens)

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
	for id in BUTTONS:
		if not rects.has(id):
			continue
		var r: Dictionary = rects[id]
		var c: Vector2 = r["c"]
		var rad: float = r["r"]
		var down := is_pressed(id)
		var op: float = TS.opacity * (TS.DIM if _dimmed.has(id) else 1.0)
		var fill := TS.COLOR_BTN_DOWN if down else TS.COLOR_BTN_UP
		var fill_a: float = float(TS.ALPHA["btn_fill_down"] if down else TS.ALPHA["btn_fill_up"]) * op
		canvas.draw_circle(c, rad, Color(fill.r, fill.g, fill.b, fill_a))
		var arc := TS.COLOR_ARC
		canvas.draw_arc(c, rad - 2.0, 0.0, TAU, 48, Color(arc.r, arc.g, arc.b, float(TS.ALPHA["btn_arc"]) * op), 3.0)
		var label: String = LABELS[id]
		var fs := int(rad * (0.36 if id == &"attack" else 0.30)) if id != &"pause" else int(rad * 0.7)
		var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		var lc := TS.COLOR_LABEL
		canvas.draw_string(font, c + Vector2(-tw * 0.5, fs * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(lc.r, lc.g, lc.b, float(TS.ALPHA["btn_label"]) * op))
	if _stick_finger != -1:
		var op2: float = TS.opacity
		var up_c := TS.COLOR_BTN_UP
		var arc2 := TS.COLOR_ARC
		canvas.draw_circle(_stick_origin, TS.stick_mm * u, Color(up_c.r, up_c.g, up_c.b, float(TS.ALPHA["stick_base"]) * op2))
		canvas.draw_arc(_stick_origin, TS.stick_mm * u, 0.0, TAU, 48, Color(arc2.r, arc2.g, arc2.b, float(TS.ALPHA["stick_arc"]) * op2), 3.0)
		var off := (_stick_pos - _stick_origin).limit_length(TS.stick_mm * u)
		canvas.draw_circle(_stick_origin + off, 5.0 * u, Color(arc2.r, arc2.g, arc2.b, float(TS.ALPHA["stick_knob"]) * op2))
