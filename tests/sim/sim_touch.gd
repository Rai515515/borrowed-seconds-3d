extends Node
## T1 touch layer test. Each button fires its action and release clears it; two or three fingers work together
## (move + camera + attack); a cancelled touch / focus loss / paused tree never leaves an input stuck; keyboard hides
## the layer and a touch brings it back; no control overlaps the HUD at 16:9 and 20:9; menus work by tap.
## Run: godot --headless --fixed-fps 60 res://tests/sim/sim_touch.tscn
const TC := preload("res://ui/touch/touch_controls.gd")
var fails := 0
var tc: Node
var m: Node
var player: Player
var rig: CameraRig

func check(ok: bool, msg: String) -> void:
	if ok:
		print("  ok   ", msg)
	else:
		fails += 1
		print("  FAIL ", msg)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func touch(i: int, pos: Vector2, down: bool, canceled: bool = false) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = i
	ev.position = pos
	ev.pressed = down
	ev.canceled = canceled
	tc._input(ev)

func drag(i: int, pos: Vector2, rel: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = i
	ev.position = pos
	ev.relative = rel
	tc._input(ev)

func btn(id: String) -> Vector2:
	return tc.rects[id]["c"]

func click(c: Control) -> void:
	var p := c.get_global_rect().get_center()
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = p
		ev.global_position = p
		ev.pressed = down
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		get_viewport().push_input(ev, false)
		await frames(2)

func collect(node: Node, out: Array) -> void:
	for c in node.get_children():
		if c is Control:
			var ctl := c as Control
			var n: Node = ctl
			var under := false
			while n != null:
				if n.has_meta("hud_underlay"):
					under = true
				n = n.get_parent()
			var cls := ctl.get_class()
			if ctl.is_visible_in_tree() and not under and cls != "VBoxContainer" and cls != "HBoxContainer":
				out.append(ctl)
		collect(c, out)

func _ready() -> void:
	Save.persist = false
	TouchSettings.reset()
	TC.force = true
	var old_touch := TouchSettings.to_dict()
	TouchSettings.aim_assist = false
	TouchSettings.compact_controls = false
	var saved_touch := TouchSettings.to_dict()
	TouchSettings.from_dict(saved_touch)
	check(not TouchSettings.aim_assist_enabled() and not TouchSettings.compact_controls, "saved controls restore chosen modes")
	TouchSettings.from_dict(old_touch)
	TC.dpi_override = 270.0   # a 400 dpi phone whose 1080 px height is scaled down to the 720 logical px canvas
	get_window().size = Vector2i(1280, 720)
	await frames(2)
	m = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	await frames(8)
	player = m.get_node("Player")
	rig = get_tree().get_first_node_in_group("camera_rig")
	tc = player.get_node_or_null("TouchControls")
	check(tc != null, "touch layer is attached to the player")
	if tc == null:
		_finish()
		return
	await frames(3)
	check(tc.shown, "layer is shown on a touch device")
	check(tc.rects.has("more") and not tc.rects.has("lock_on") and not tc.rects.has("heal"), "default compact hides secondary buttons")
	touch(7, btn("more"), true)
	touch(7, btn("more"), false)
	await frames(1)
	check(tc.rects.has("lock_on") and tc.rects.has("heal"), "MORE instantly reveals secondary buttons")
	# --- each button fires its action, release clears it
	for id in ["attack", "dodge", "jump", "gun", "lock_on", "borrow", "heal"]:
		touch(1, btn(id), true)
		await frames(1)
		check(Input.is_action_pressed(id), "%s button presses the %s action" % [id, id])
		touch(1, btn(id), false)
		await frames(1)
		check(not Input.is_action_pressed(id), "releasing %s clears it" % id)
	# --- joystick: left half, floating
	touch(2, Vector2(260, 480), true)
	drag(2, Vector2(260 + 200, 480), Vector2(200, 0))
	await frames(1)
	check(Input.get_action_strength("move_right") > 0.9 and Input.get_action_strength("move_left") == 0.0, "stick right gives move_right")
	drag(2, Vector2(260 + 200, 480 - 200), Vector2(0, -200))
	await frames(1)
	check(Input.get_action_strength("move_forward") > 0.3, "stick up adds move_forward")
	# --- three fingers at once: stick (2) held, attack (3), camera drag (4)
	var yaw0 := rig.yaw
	touch(3, btn("attack"), true)
	touch(4, Vector2(900, 250), true)
	drag(4, Vector2(960, 250), Vector2(60, 0))
	var yaw1 := rig.yaw
	await frames(1)
	await frames(4)
	print("  debug yaw0=%.3f yaw_after_drag=%.3f yaw_4_frames_later=%.3f" % [yaw0, yaw1, rig.yaw])
	check(Input.get_action_strength("move_forward") > 0.3 and Input.is_action_pressed("attack") and absf(yaw1 - yaw0) > 0.05,
		"move + attack + camera drag work together (yaw moved %.3f)" % (yaw1 - yaw0))
	touch(3, btn("attack"), false)
	await frames(1)
	check(not Input.is_action_pressed("attack") and Input.get_action_strength("move_forward") > 0.3, "lifting the attack finger leaves the stick alone")
	touch(2, Vector2(460, 280), false)
	touch(4, Vector2(960, 250), false)
	await frames(1)
	check(Input.get_action_strength("move_forward") == 0.0 and Input.get_action_strength("move_right") == 0.0, "lifting the stick clears all movement")
	# Browser regression: corrupt relative, overlapping fingers and pointer-derived mouse input.
	var p_stick := Vector2(220, 380)
	touch(11, p_stick, true)
	drag(11, p_stick + Vector2(0, -150), Vector2(0, -150))
	var p_cam := Vector2(860, 180)
	touch(12, p_cam, true)
	var start_yaw := rig.yaw
	drag(12, p_cam + Vector2(40, 0), Vector2(1900, -999))
	check(absf(rig.yaw - start_yaw + 40.0 * TouchSettings.cam_sens) < 0.001, "camera uses only its own positions, not corrupt browser relative")
	var stable := rig.yaw
	touch(13, Vector2(300, 300), true)
	drag(13, Vector2(80, 80), Vector2(-220, -220))
	touch(14, Vector2(1000, 190), true)
	drag(14, Vector2(1150, 220), Vector2(150, 30))
	touch(11, Vector2(900, 170), true) # duplicate press must never steal the stick
	check(absf(rig.yaw - stable) < 0.001 and tc.is_camera_dragging(), "secondary fingers and duplicate press cannot rotate or steal camera")
	await frames(1)
	check(Input.get_action_strength("move_forward") > 0.9, "camera and extra contacts preserve held forward")
	var mouse := InputEventMouseMotion.new()
	mouse.relative = Vector2(800, 100)
	mouse.device = 0
	rig._unhandled_input(mouse)
	mouse.device = InputEvent.DEVICE_ID_EMULATION
	rig._unhandled_input(mouse)
	check(absf(rig.yaw - stable) < 0.001, "synthetic and physical-looking mouse motion are ignored on touch")
	drag(12, Vector2(120, 700), Vector2(-780, 520))
	check(absf(rig.yaw - stable) < 0.001, "impossible coordinate jump is rebased without snapping camera")
	drag(12, Vector2(140, 700), Vector2(20, 0))
	check(absf(rig.yaw - stable + 20.0 * TouchSettings.cam_sens) < 0.001, "camera recovers with normal relative movement after rebase")
	for i in [13, 14, 12]:
		touch(i, Vector2(140, 700), false)
	# Long sideways walk used to feed camera-relative player velocity back to yaw.
	drag(11, Vector2(470, 380), Vector2(250, 150))
	var before_strafe := rig.yaw
	await frames(125)
	check(absf(rig.yaw - before_strafe) < 0.001, "camera holds orientation during long touch-controlled strafing")
	touch(11, Vector2(470, 380), false)
	# Two fingers on the same button: do not release until the final one lifts.
	touch(15, btn("attack"), true)
	touch(16, btn("attack"), true)
	touch(15, btn("attack"), false)
	await frames(1)
	check(Input.is_action_pressed("attack"), "releasing one duplicate attack contact leaves the other held")
	touch(16, btn("attack"), false)
	await frames(1)
	check(not Input.is_action_pressed("attack"), "last attack contact releases")
	# Closing More while an optional button is held releases only that option.
	touch(17, Vector2(230, 350), true)
	drag(17, Vector2(230, 220), Vector2(0, -130))
	touch(18, btn("heal"), true)
	touch(19, btn("more"), true)
	touch(19, btn("more"), false)
	await frames(1)
	check(not tc.rects.has("heal") and not Input.is_action_pressed("heal") and Input.is_action_pressed("move_forward"), "closing MORE releases hidden option without clearing movement")
	touch(17, Vector2(230, 220), false)
	touch(18, Vector2.ZERO, false)
	touch(20, btn("more"), true)
	touch(20, btn("more"), false)
	await frames(1)
	# Exercise Godot's real viewport event routing, as well as direct synthetic
	# input above. Move with one contact; look with the other.
	var routed_touch := InputEventScreenTouch.new()
	routed_touch.index = 21
	routed_touch.position = Vector2(240, 390)
	routed_touch.pressed = true
	get_viewport().push_input(routed_touch)
	var routed_cam := InputEventScreenTouch.new()
	routed_cam.index = 22
	routed_cam.position = Vector2(940, 180)
	routed_cam.pressed = true
	get_viewport().push_input(routed_cam)
	var route_yaw := rig.yaw
	var routed_move := InputEventScreenDrag.new()
	routed_move.index = 21
	routed_move.position = Vector2(240, 240)
	get_viewport().push_input(routed_move)
	var routed_look := InputEventScreenDrag.new()
	routed_look.index = 22
	routed_look.position = Vector2(990, 180)
	get_viewport().push_input(routed_look)
	await frames(2)
	check(Input.is_action_pressed("move_forward") and absf(rig.yaw - route_yaw + 50.0 * TouchSettings.cam_sens) < 0.001, "viewport-routed move and look work together")
	routed_touch.pressed = false
	routed_cam.pressed = false
	get_viewport().push_input(routed_touch)
	get_viewport().push_input(routed_cam)
	await frames(1)
	check(not Input.is_action_pressed("move_forward") and not tc.is_camera_dragging(), "viewport-routed releases clear both controls")
	# --- never stuck
	touch(1, btn("attack"), true)
	touch(2, Vector2(260, 480), true)
	drag(2, Vector2(400, 480), Vector2(140, 0))
	await frames(1)
	touch(1, btn("attack"), false, true)
	await frames(1)
	check(not Input.is_action_pressed("attack"), "a cancelled touch releases the button")
	touch(1, btn("dodge"), true)
	tc.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames(1)
	check(not Input.is_action_pressed("dodge") and Input.get_action_strength("move_right") == 0.0, "app focus loss releases everything")
	touch(1, btn("jump"), true)
	get_tree().paused = true
	await frames(3)
	check(not Input.is_action_pressed("jump") and not tc.shown, "pausing the tree releases inputs and hides the layer")
	get_tree().paused = false
	await frames(3)
	check(tc.shown, "layer comes back after the pause")
	# --- P2.4: move + camera + Borrow together; holds release on pause / focus loss / cancel
	touch(2, Vector2(260, 480), true)
	drag(2, Vector2(260, 280), Vector2(0, -200))
	touch(3, btn("borrow"), true)
	touch(4, Vector2(900, 120), true)
	var y0 := rig.yaw
	drag(4, Vector2(960, 120), Vector2(60, 0))
	var y1 := rig.yaw
	await frames(2)
	check(Input.is_action_pressed("borrow") and Input.get_action_strength("move_forward") > 0.3 and absf(y1 - y0) > 0.05,
		"move + camera + Borrow work together")
	for i in [2, 3, 4]:
		touch(i, Vector2(960, 120), false)
	await frames(1)
	for id in ["borrow", "heal"]:
		touch(1, btn(id), true)
		get_tree().paused = true
		await frames(3)
		check(not Input.is_action_pressed(id), "pause releases held %s" % id)
		get_tree().paused = false
		await frames(3)
		touch(1, btn(id), true)
		tc.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
		await frames(1)
		check(not Input.is_action_pressed(id), "focus loss releases held %s" % id)
		touch(1, btn(id), true)
		await frames(1)
		touch(1, btn(id), false, true)
		await frames(1)
		check(not Input.is_action_pressed(id), "a cancelled touch releases %s" % id)
	# --- P2.3: dim when unavailable
	player.health.current = player.health.max_health
	await frames(2)
	check(tc.is_dimmed(&"heal") and not tc.is_dimmed(&"borrow"), "full HP dims Heal only")
	player.health.current = 40.0
	await frames(2)
	check(not tc.is_dimmed(&"heal"), "hurt: Heal lights up")
	var sec := TimeDebt.seconds
	TimeDebt.seconds = 0.0
	TimeDebt.debt = TimeDebt.credit_line
	await frames(2)
	check(tc.is_dimmed(&"heal") and tc.is_dimmed(&"borrow"), "no Seconds and no credit dims Heal and Borrow")
	TimeDebt.seconds = sec
	TimeDebt.debt = 0.0
	player.health.current = player.health.max_health
	await frames(2)
	# --- keyboard / gamepad hides it, a touch brings it back
	TC.force = false
	var kev := InputEventKey.new()
	kev.keycode = KEY_W
	kev.pressed = true
	tc._input(kev)
	await frames(2)
	check(not tc.shown, "a key press hides the touch controls")
	var jev := InputEventJoypadButton.new()
	jev.button_index = JOY_BUTTON_A
	jev.pressed = true
	tc._input(jev)
	check(not tc.touch_mode, "a gamepad press keeps them hidden")
	touch(1, Vector2(900, 300), true)
	touch(1, Vector2(900, 300), false)
	await frames(2)
	check(tc.shown, "a touch shows them again")
	TC.force = true
	TouchSettings.aim_assist = false
	touch(23, btn("gun"), true)
	await frames(2)
	var hud_check: Hud = m.get_node("Hud")
	check(hud_check.aim_reticle.visible, "manual aim displays a subtle reticle while using gun")
	touch(23, btn("gun"), false)
	await frames(2)
	check(not hud_check.aim_reticle.visible, "reticle disappears when gun is released")
	TouchSettings.aim_assist = true
	# --- sizes and overlap at 16:9 and 20:9
	var hud: Hud = m.get_node("Hud")
	hud.debug_stress()
	await frames(8)
	for size in [Vector2i(1280, 720), Vector2i(1600, 720)]:
		get_window().size = size
		await frames(4)
		tc.relayout()
		var tag := "%dx%d" % [size.x, size.y]
		var vp := get_viewport().get_visible_rect()
		var boxes: Dictionary = {}
		for id in tc.rects:
			if id == "interact":
				continue
			var r: Dictionary = tc.rects[id]
			var c: Vector2 = r["c"]
			var rad: float = r["r"]
			boxes[id] = Rect2(c - Vector2(rad, rad), Vector2(rad, rad) * 2.0)
			check(rad * 2.0 >= 12.0 * tc.u - 0.5, "%s: %s is at least 12 mm across (%.0f px, 12 mm = %.0f px)" % [tag, id, rad * 2.0, 12.0 * tc.u])
			check(vp.grow(-8.0).encloses(boxes[id]), "%s: %s is inside the screen" % [tag, id])
		boxes["interact"] = tc.rects["interact"]["rect"]
		check((boxes["interact"] as Rect2).size.x >= 12.0 * tc.u, "%s: interact is at least 12 mm wide" % tag)
		var ids: Array = boxes.keys()
		var bad: Array = []
		for a in ids.size():
			for b in range(a + 1, ids.size()):
				if (boxes[ids[a]] as Rect2).intersects(boxes[ids[b]]):
					bad.append("%s x %s" % [ids[a], ids[b]])
		check(bad.is_empty(), "%s: no two touch controls overlap %s" % [tag, bad])
		var hudc: Array = []
		collect(hud, hudc)
		var hbad: Array = []
		for c in hudc:
			if c == hud.help_label:
				continue   # hidden on a real touch device
			for id in ids:
				if (c as Control).get_global_rect().intersection(boxes[id]).get_area() > 0.5:
					hbad.append("%s x %s %s" % [id, c.name, (c as Control).get_global_rect()])
		check(hbad.is_empty(), "%s: no touch control overlaps the HUD %s" % [tag, hbad])
	await _check_layout_extremes(hud)
	get_window().size = Vector2i(1280, 720)
	await frames(4)
	# --- menus by tap: pause button -> pause menu -> Resume by tap
	var mc: MissionController = m.get_node("MissionController")
	touch(1, btn("pause"), true)
	await frames(3)
	touch(1, btn("pause"), false)
	await frames(3)
	var pm: PauseMenu = null
	for c in mc.get_children():
		if c is PauseMenu:
			pm = c
	check(pm != null and get_tree().paused, "the Pause button opens the pause menu")
	if pm != null:
		var btns := pm.find_children("*", "Button", true, false)
		var all_tall := true
		for b in btns:
			if (b as Button).size.y < 55.0:
				all_tall = false
		check(btns.size() >= 2 and all_tall, "pause menu buttons are thumb-sized")
		var vpr := get_viewport().get_visible_rect()
		check(vpr.encloses((btns[btns.size() - 1] as Button).get_global_rect()), "pause menu: last button is on screen")
		var hint_text := ""
		for l in pm.find_children("*", "Label", true, false):
			hint_text += (l as Label).text + "\n"
		check(not hint_text.contains("Shift dodge") and not hint_text.contains("Hold E Overclock")
			and hint_text.contains("Left half: drag to move") and hint_text.contains("Hold ATTACK after a string"),
			"pause menu hides keyboard hints on touch and shows touch hints")
		# P1.2: Touch controls page sliders apply at once, Reset restores defaults
		var tbtn: Button = null
		for b in btns:
			if (b as Button).text == "Touch controls":
				tbtn = b
		check(tbtn != null, "pause menu has a Touch controls page button")
		if tbtn != null:
			await click(tbtn)
			await frames(2)
			var r0: float = float(tc.rects["attack"]["r"])
			check(pm.aim_toggle != null and pm.compact_toggle != null, "settings exposes aim assist and compact layout")
			await click(pm.aim_toggle)
			check(not TouchSettings.aim_assist_enabled() and not bool(TouchSettings.to_dict()["aim_assist"]), "aim assist toggles and serializes for both input methods")
			await click(pm.compact_toggle)
			check(not TouchSettings.compact_controls and tc.rects.has("heal") and not tc.rects.has("more"), "full mode reveals options without MORE")
			await click(pm.compact_toggle)
			check(TouchSettings.compact_controls, "compact mode is restorable")
			(pm.sliders["button_scale"] as HSlider).value = 1.08
			(pm.sliders["opacity"] as HSlider).value = 0.5
			(pm.sliders["stick_mm"] as HSlider).value = 13.0
			(pm.sliders["cam_sens"] as HSlider).value = 0.006
			await frames(2)
			check(absf(TouchSettings.button_scale - 1.08) < 0.02 and float(tc.rects["attack"]["r"]) > r0 + 1.0,
				"button size slider changes the touch layout at once")
			check(absf(TouchSettings.opacity - 0.5) < 0.02 and absf(TouchSettings.stick_mm - 13.0) < 0.01
				and absf(TouchSettings.cam_sens - 0.006) < 0.0002, "opacity / stick / camera sliders apply at once")
			var reset_btn: Button = null
			var back_btn: Button = null
			for b in pm.find_children("*", "Button", true, false):
				if (b as Button).text == "Reset to default":
					reset_btn = b
				elif (b as Button).text == "Back":
					back_btn = b
			check(reset_btn != null and back_btn != null, "touch page has Reset and Back buttons")
			if reset_btn != null:
				await click(reset_btn)
				await frames(2)
				check(absf(TouchSettings.button_scale - 1.0) < 0.001 and absf(TouchSettings.opacity - float(TouchSettings.DEFAULTS["opacity"])) < 0.001
					and TouchSettings.aim_assist_enabled() and TouchSettings.compact_controls
					and absf(TouchSettings.stick_mm - 11.0) < 0.01 and absf(TouchSettings.cam_sens - 0.0045) < 0.00005
					and absf(float(tc.rects["attack"]["r"]) - r0) < 0.5, "Reset to default restores the touch controls")
			if back_btn != null:
				await click(back_btn)
				await frames(2)
				check(pm.main_box.visible and not pm.touch_page.visible, "Back returns to the pause page")
		await click(btns[0])
		check(not get_tree().paused, "tapping Resume closes the pause menu")
	await _menus_by_tap()
	_finish()


## P1.4: every slider extreme at 16:9 and 20:9: >= 12 mm, inside the safe area, no overlaps with the HUD.
func _check_layout_extremes(hud: Hud) -> void:
	var TS := preload("res://data/touch/touch_settings.gd")
	var cases: Array = []
	for key in TS.LIMITS:
		cases.append({"tag": "%s min" % key, "vals": {key: TS.LIMITS[key][0]}})
		cases.append({"tag": "%s max" % key, "vals": {key: TS.LIMITS[key][1]}})
	var all_min := {}
	var all_max := {}
	for key in TS.LIMITS:
		all_min[key] = TS.LIMITS[key][0]
		all_max[key] = TS.LIMITS[key][1]
	cases.append({"tag": "all min", "vals": all_min})
	cases.append({"tag": "all max", "vals": all_max})
	for cs in cases:
		TS.reset()
		for k in cs["vals"]:
			TS.set_value(k, float(cs["vals"][k]))
		for size in [Vector2i(1280, 720), Vector2i(1600, 720)]:
			get_window().size = size
			await frames(2)
			tc.relayout()
			await frames(1)
			var tag := "%s %dx%d" % [cs["tag"], size.x, size.y]
			var vp := get_viewport().get_visible_rect()
			var boxes: Dictionary = {}
			var bad_boxes: Array = []
			for id in tc.rects:
				if id == "interact":
					continue
				var r: Dictionary = tc.rects[id]
				var c: Vector2 = r["c"]
				var rad: float = r["r"]
				boxes[id] = Rect2(c - Vector2(rad, rad), Vector2(rad, rad) * 2.0)
				if rad * 2.0 < 12.0 * tc.u - 0.5:
					bad_boxes.append("%s %.1fmm" % [id, rad * 2.0 / tc.u])
				if not vp.grow(-1.0).encloses(boxes[id]):
					bad_boxes.append("%s off screen" % id)
			boxes["interact"] = tc.rects["interact"]["rect"]
			if (boxes["interact"] as Rect2).size.x < 12.0 * tc.u:
				bad_boxes.append("interact %.1fmm" % ((boxes["interact"] as Rect2).size.x / tc.u))
			if not vp.grow(-1.0).encloses(boxes["interact"]):
				bad_boxes.append("interact off screen")
			var ids: Array = boxes.keys()
			for a in ids.size():
				for b in range(a + 1, ids.size()):
					if (boxes[ids[a]] as Rect2).intersects(boxes[ids[b]]):
						bad_boxes.append("%s x %s" % [ids[a], ids[b]])
			var hudc: Array = []
			collect(hud, hudc)
			for c in hudc:
				if c == hud.help_label:
					continue
				for id in ids:
					if (c as Control).get_global_rect().intersection(boxes[id]).get_area() > 0.5:
						bad_boxes.append("%s x HUD %s" % [id, c.name])
			check(bad_boxes.is_empty(), "%s: 12 mm, safe area, no overlaps %s" % [tag, bad_boxes])
	TS.reset()
	tc.relayout()
	await frames(2)

func _menus_by_tap() -> void:
	var vpr := get_viewport().get_visible_rect()
	# shop, board, info panel (hub screens) in a bare scene
	var holder := Node.new()
	add_child(holder)
	var shop := Shop.open(holder)
	await frames(3)
	var tabs: Array[Button] = shop.tab_buttons
	await click(tabs[1])
	check(shop.tab == 1, "shop: tapping the Moves tab switches tab")
	var leave := shop.find_child("Leave", true, false) as Button
	check(vpr.encloses(leave.get_global_rect()) and leave.size.y >= 55.0, "shop: Leave button is on screen and thumb-sized")
	await click(leave)
	await frames(2)
	check(not is_instance_valid(shop) or shop.is_queued_for_deletion(), "shop: tapping Leave closes it")
	var board := MissionBoard.open(holder)
	await frames(3)
	await click(board.cards[0])
	check(board.selected == 1 and not board.head_btn.disabled, "board: tapping the card selects Mission 1")
	check(vpr.encloses(board.leave_btn.get_global_rect()), "board: Leave button is on screen")
	await click(board.leave_btn)
	await frames(2)
	check(not is_instance_valid(board) or board.is_queued_for_deletion(), "board: tapping Leave closes it")
	var info := InfoPanel.open(holder, "test")
	await frames(3)
	await click(info.close_btn)
	await frames(2)
	check(not is_instance_valid(info) or info.is_queued_for_deletion(), "info panel: tapping Close closes it")
	get_tree().paused = false

func _finish() -> void:
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
