extends CanvasLayer
## Touch layer: floating joystick (left half), camera drag (right half), Attack / Dodge / Jump / Pause / Gun / Lock / Borrow / Heal buttons.
## Borrow and Heal are holds (finger down = action held). A button dims while its move is not available.
## It only SENDS the existing input actions (move_*, attack, dodge, jump, pause, gun, lock_on, borrow, heal); combat code is untouched.
##  - every finger is tracked by its own index (true multi-touch);
##  - a lifted finger, a cancelled touch, a menu opening, the app losing focus or the layer hiding releases everything;
##  - it shows on touch devices and hides as soon as a key or gamepad is used (and returns on the next touch).
## Sizes are in millimetres (converted with the screen dpi), 12 mm target unless the usable viewport cannot fit the full tray.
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
const BTN_MORE := &"more"
const BTN_SPECIAL := &"special"   # LAUNCH on the ground, SLAM in the air (no Lock or stick direction needed)
const OPTIONAL: Array[StringName] = [BTN_LOCK, BTN_HEAL, BTN_SWITCH]
const BUTTONS: Array[StringName] = [BTN_ATTACK, BTN_DODGE, BTN_JUMP, BTN_PAUSE, BTN_GUN, BTN_LOCK, BTN_BORROW, BTN_HEAL, BTN_SWITCH, BTN_MORE, BTN_SPECIAL]
const LABELS := {&"attack": "ATTACK", &"dodge": "DODGE", &"jump": "JUMP", &"pause": "II", &"gun": "GUN", &"lock_on": "LOCK",
	&"borrow": "BORROW", &"heal": "HEAL", &"weapon_switch": "SWITCH", &"more": "MORE", &"special": "LAUNCH"}

static var force: bool = false           # tests / `--touch` on a desktop
static var dpi_override: float = 0.0     # tests: pretend to be a phone
static var runtime_touch: bool = false   # some hybrid web browsers report touch only after first contact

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
var _camera_finger: int = -1
var _more_open: bool = false
var canvas: Control
var _dimmed: Array[StringName] = []
var _special_kind: StringName = &"launch"

static func wanted() -> bool:
	return force or runtime_touch or DisplayServer.is_touchscreen_available() or OS.get_cmdline_user_args().has("--touch")

static func attach(parent: Node, for_player: Node) -> Node:
	if not wanted() and not OS.has_feature("web"):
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
		bt.text = bt.text.replace(" (Esc)", "")      # there is no such key on a phone
		bt.custom_minimum_size.y = maxf(bt.custom_minimum_size.y, min_h)

# ---------- layout ----------
static func px_per_mm(vp: Vector2, win: Vector2i) -> float:
	var dpi := dpi_override if dpi_override > 0.0 else float(DisplayServer.screen_get_dpi())
	if dpi <= 0.0:
		dpi = TS.FALLBACK_DPI
	var scale := float(win.y) / maxf(vp.y, 1.0)
	return clampf(dpi / 25.4 / maxf(scale, 0.01), TS.DPI_MIN, TS.DPI_MAX)

## Reserve the entire optional tray even when closed. Opening MORE while
## holding attack must not move the primary cluster under another thumb.
static func fit_unit(w: float, h: float, um: float, margin: float) -> float:
	var bs: float = TS.button_scale
	var attack := maxf(TS.MIN_MM, TS.ATTACK_R * bs * 2.0)
	var small := maxf(TS.MIN_MM, TS.SMALL_R * bs * 2.0)
	var pause_size := maxf(TS.MIN_MM, TS.PAUSE_R * bs * 2.0)
	var width_units := attack + 4.0 * (small + TS.GAP)
	var height_units := attack + small + TS.INTERACT_H * bs + pause_size + TS.GAP * 3.0
	var mb := maxf(margin * 0.6, TS.BOTTOM_MIN_PX)
	var max_w := (w * 0.63 - margin) / width_units
	var max_h := (h - 2.0 * mb) / height_units
	return maxf(0.1, minf(um, minf(max_w, max_h)))

## Right-hand button layout for a W x H logical screen and `um` px per mm. `margin` = safe-area margin.
static func layout(w: float, h: float, um: float, margin: float, with_pause: bool = true, show_optional: bool = false) -> Dictionary:
	um = fit_unit(w, h, um, margin)
	var bs: float = TS.button_scale
	# Visuals are smaller and lighter; hit areas stay at least 12 mm across.
	var ra := maxf(TS.MIN_MM * 0.5, TS.ATTACK_R * bs) * um
	var rb := maxf(TS.MIN_MM * 0.5, TS.SMALL_R * bs) * um
	var rp := maxf(TS.MIN_MM * 0.5, TS.PAUSE_R * bs) * um
	var gap := TS.GAP * um
	var mb := maxf(margin * 0.6, TS.BOTTOM_MIN_PX)
	var d := {}
	var attack := Vector2(w - margin - ra, h - mb - ra)
	var jy := attack.y - ra - gap - rb
	var dx := attack.x - ra - gap - rb
	var dy := attack.y
	var gx := dx - 2.0 * rb - gap
	d["attack"] = {"c": attack, "r": ra}
	d["jump"] = {"c": Vector2(attack.x, jy), "r": rb}
	d["dodge"] = {"c": Vector2(dx, dy), "r": rb}
	d["gun"] = {"c": Vector2(gx, dy), "r": rb}
	if with_pause:
		d["pause"] = {"c": Vector2(w - maxf(margin, minf(TS.PAUSE_HUD_W, w * 0.25)) - gap - rp, mb + rp), "r": rp}
		d["borrow"] = {"c": Vector2(dx, jy), "r": rb}
		d["special"] = {"c": Vector2(gx, jy), "r": rb}
		var lx := gx - 2.0 * rb - gap
		var lx2 := lx - 2.0 * rb - gap
		if TS.compact_controls:
			d["more"] = {"c": Vector2(lx, jy), "r": rb}   # one step out: LAUNCH / SLAM keeps the thumb's spot
		if show_optional or not TS.compact_controls:
			d["lock_on"] = {"c": Vector2(lx, dy), "r": rb}
			d["heal"] = {"c": Vector2(lx2 if TS.compact_controls else lx, jy), "r": rb}
			d["weapon_switch"] = {"c": Vector2(lx2, dy), "r": rb}
	else:
		# Towns need only locomotion and the context action. The combat row is hidden.
		d.erase("attack")
		d.erase("gun")
	var jc: Vector2 = d["jump"]["c"]
	var iw := maxf(TS.MIN_MM, TS.INTERACT_W * bs) * um
	var ih := TS.INTERACT_H * bs * um
	d["interact"] = {"rect": Rect2(Vector2(jc.x + rb - iw, jc.y - rb - gap - ih), Vector2(iw, ih))}
	return d

func _safe_margin(vp: Vector2) -> float:
	var win := get_window().size
	var sa := DisplayServer.get_display_safe_area()
	var scr := DisplayServer.screen_get_size()
	var m := TS.MARGIN_PX
	# Safari reports physical screen data and a separate visual viewport.
	# The HTML host insets the canvas, so these cannot be subtracted again.
	if OS.has_feature("web"):
		return m
	if sa.size.x > 0 and scr.x > 0:
		var k := vp.x / maxf(float(win.x), 1.0)
		m = maxf(m, (float(scr.x) - float(sa.end.x)) * k)
		m = maxf(m, float(sa.position.x) * k)
	return minf(m, minf(vp.x * 0.16, vp.y * 0.20))

func relayout(cancel_active: bool = true) -> void:
	if cancel_active:
		release_all()
	var vp := get_viewport().get_visible_rect().size
	var margin := _safe_margin(vp)
	u = fit_unit(vp.x, vp.y, px_per_mm(vp, get_window().size), margin)
	var hub: bool = player != null and bool(player.get("hub_mode"))
	rects = layout(vp.x, vp.y, u, margin, not hub, _more_open)
	if not _has_second_weapon():
		rects.erase("weapon_switch")
	if canvas != null:
		canvas.queue_redraw()

# ---------- lifecycle ----------
func _ready() -> void:
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	touch_mode = wanted()
	if touch_mode and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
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
	if shown and rects.has("pause") and rects.has("weapon_switch") != (_has_second_weapon() and (_more_open or not TS.compact_controls)):
		relayout()
	if shown:
		var kind: StringName = (player as Player).special_kind() if player is Player else &"launch"
		if kind != _special_kind:
			_special_kind = kind
			canvas.queue_redraw()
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
	if not p.special_ready():
		out.append(BTN_SPECIAL)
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
	if is_instance_valid(player) and player is Player:
		(player as Player).special_cancel()
	_stick_finger = -1
	_camera_finger = -1
	_stick_pos = _stick_origin
	for a in _taps:
		_send(a, false)
	_taps.clear()
	if canvas != null and is_instance_valid(canvas):
		canvas.queue_redraw()

func _set_move(v: Vector2) -> void:
	# v: x right, y down (screen). Actions: right/left on x, back/forward on y.
	_send(&"move_right", v.x > 0.0, absf(v.x))
	_send(&"move_left", v.x < 0.0, absf(v.x))
	_send(&"move_back", v.y > 0.0, absf(v.y))
	_send(&"move_forward", v.y < 0.0, absf(v.y))

# ---------- touch handling ----------
func _button_at(p: Vector2) -> StringName:
	# If enlarged hit rings touch, choose the nearest centre, not an arbitrary list order.
	var best := &""
	var closest := INF
	for id in BUTTONS:
		if rects.has(id):
			var r: Dictionary = rects[id]
			var distance := p.distance_to(r["c"])
			if distance <= float(r["r"]) * TS.HIT_SLOP and distance < closest:
				best = id
				closest = distance
	return best

func is_camera_dragging() -> bool:
	return _camera_finger != -1

func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		if event is InputEventKey and (event as InputEventKey).echo:
			return
		if touch_mode and not force:
			touch_mode = false
			runtime_touch = false
			_set_shown(false)
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if not touch_mode:
				touch_mode = true
				runtime_touch = true
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			# Do not lose the first touch on a scene transition or on switching
			# from keyboard to touch.
			if not shown and not get_tree().paused and not _overlay_open():
				_set_shown(true)
		if st.canceled or not st.pressed:
			_finger_up(st.index)
		elif shown and not get_tree().paused and not _overlay_open():
			_finger_down(st.index, st.position)
	elif event is InputEventScreenDrag and shown and not get_tree().paused and not _overlay_open():
		var sd := event as InputEventScreenDrag
		_finger_drag(sd.index, sd.position, sd.relative)

func _context_at(p: Vector2) -> bool:
	for c in get_tree().get_nodes_in_group("touch_context_buttons"):
		var b: Button = c.get("button")
		if b != null and b.is_visible_in_tree() and b.get_global_rect().grow(6.0).has_point(p):
			return true
	return false

func _toggle_more() -> void:
	_more_open = not _more_open
	if not _more_open:
		# Closing the tray must release a held optional control, but never move/camera fingers.
		for index in _fingers.keys():
			var f: Dictionary = _fingers[index]
			if f["role"] == "btn" and OPTIONAL.has(f["id"]):
				_finger_up(index)
	relayout(false)

func _finger_down(i: int, p: Vector2) -> void:
	if _fingers.has(i):
		return   # duplicate press for same index never changes that finger's role
	var vp := get_viewport().get_visible_rect().size
	var id := _button_at(p)
	if _context_at(p):
		_fingers[i] = {"role": "ui"}
	elif id == BTN_MORE:
		_fingers[i] = {"role": "ui"}
		_toggle_more()
	elif id != &"":
		_fingers[i] = {"role": "btn", "id": id}
		if id == BTN_PAUSE:
			_send(BTN_PAUSE, true)
			_taps.append(BTN_PAUSE)
		elif id == BTN_SPECIAL:
			if player is Player:
				(player as Player).special_down()
		else:
			_send(id, true)
		canvas.queue_redraw()
	elif p.x < vp.x * 0.5:
		if _stick_finger != -1:
			_fingers[i] = {"role": "ignored"}
			return
		_stick_finger = i
		_stick_origin = p
		_stick_pos = p
		_fingers[i] = {"role": "stick"}
		canvas.queue_redraw()
	elif _camera_finger == -1:
		_camera_finger = i
		_fingers[i] = {"role": "cam", "last": p}
	else:
		_fingers[i] = {"role": "ignored"}   # a second camera finger cannot steal ownership

func _finger_drag(i: int, p: Vector2, _rel: Vector2) -> void:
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
			if i != _camera_finger:
				return
			# Browser coalescing can supply a relative vector from another contact.
			# Compute it from this finger's own last position and normalize to the
			# reference landscape height; discard impossible coordinate jumps.
			var last: Vector2 = _fingers[i]["last"]
			_fingers[i]["last"] = p
			var h := maxf(get_viewport().get_visible_rect().size.y, 1.0)
			var delta := (p - last) * (720.0 / h)
			if delta.length() > 300.0:
				return
			var rig := get_tree().get_first_node_in_group("camera_rig")
			if rig != null and rig.has_method("touch_orbit"):
				rig.touch_orbit(delta.limit_length(120.0) * TS.cam_sens)

func _finger_up(i: int) -> void:
	if not _fingers.has(i):
		return
	var f: Dictionary = _fingers[i]
	_fingers.erase(i)
	match String(f["role"]):
		"btn":
			if f["id"] == BTN_SPECIAL:
				if player is Player and not is_pressed(BTN_SPECIAL):
					(player as Player).special_up()
			elif f["id"] != BTN_PAUSE and not is_pressed(f["id"]):
				_send(f["id"], false)
		"stick":
			_stick_finger = -1
			_set_move(Vector2.ZERO)
		"cam":
			if i == _camera_finger:
				_camera_finger = -1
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
	var batch := DialBatch.new()
	var words: Array[Callable] = []
	for id in BUTTONS:
		if not rects.has(id):
			continue
		var r: Dictionary = rects[id]
		var c: Vector2 = r["c"]
		var rad: float = float(r["r"]) * (0.83 if TS.compact_controls else 0.94)
		var down := is_pressed(id)
		var op: float = TS.opacity * (TS.DIM if _dimmed.has(id) else 1.0)
		var label: String = LABELS[id]
		if id == BTN_MORE and _more_open:
			label = "LESS"
		elif id == BTN_SPECIAL and _special_kind == &"slam":
			label = "SLAM"
		TouchIcon.paint(canvas, &"slam" if label == "SLAM" else id, c, rad, down or (id == BTN_MORE and _more_open), op, label, batch, words)
	batch.flush(canvas)
	for w in words:
		w.call()
	# Taught in place until he has followed once: a tap only launches.
	var p := player as Player
	if p != null and not p.followed_once and rects.has("special") and _special_kind == &"launch" and not _dimmed.has(BTN_SPECIAL):
		var sp: Dictionary = rects["special"]
		Ui.text(canvas, Ui.TITLE, (sp["c"] as Vector2) - Vector2(0, float(sp["r"]) * 1.25), "HOLD = FOLLOW", int(clampf(float(sp["r"]) * 0.3, 10.0, 18.0)), Color(Ui.PAPER, 0.95), 1)
	if _stick_finger != -1:
		var op2: float = TS.opacity
		var up_c := TS.COLOR_BTN_UP
		var arc2 := TS.COLOR_ARC
		canvas.draw_circle(_stick_origin, TS.stick_mm * u, Color(up_c.r, up_c.g, up_c.b, float(TS.ALPHA["stick_base"]) * op2))
		canvas.draw_arc(_stick_origin, TS.stick_mm * u, 0.0, TAU, 48, Color(arc2.r, arc2.g, arc2.b, float(TS.ALPHA["stick_arc"]) * op2), 3.0)
		var off := (_stick_pos - _stick_origin).limit_length(TS.stick_mm * u)
		canvas.draw_circle(_stick_origin + off, 5.0 * u, Color(arc2.r, arc2.g, arc2.b, float(TS.ALPHA["stick_knob"]) * op2))
