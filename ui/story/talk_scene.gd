class_name TalkScene
extends CanvasLayer
## A conversation: the game holds still, the camera cuts between the people talking, one line at a time.
## Tap / any key: finish the line, then the next one. SKIP (or Esc) ends the scene. Text lives in data/story/scenes.gd.
## lines = [speaker, text]; speaker "" = narration; speaker "@" = a cue: cue(text) is called and nothing is shown
## (built in: "wide", "look NAME", "hold SECONDS", "pose NAME CLIP", "sound NAME").
## actors = speaker name -> the figure in the world. Somebody without a figure is a voice (radio, loudspeaker).
signal finished
const CHARS_PER_S := 46.0
const BAR := 39.0
const FADE_S := 0.28
static var fast: bool = DisplayServer.get_name() == "headless"      # tests and bots: play the cues, show nothing

var lines: Array = []
var actors: Dictionary = {}
var cue: Callable = Callable()
var stage: Array = []                 # [figure, position, point to look at], set while the screen is black
var index: int = -1
var done: bool = false
var _was_paused: bool = false
var _opening := false
var _reading_left := 0.0
var _typed: float = 0.0
var _hold: float = 0.0                # a cue asked for a pause without words
var _cam: Camera3D
var _old_cam: Camera3D
var _from: Vector3
var _look: Vector3
var _drift: Vector3
var _shot_t: float = 0.0
var _last_face: String = ""
var _side: Dictionary = {}
var _voices: int = 0
var _on_air: String = ""              # who is on the radio now
var _shot_set: bool = false
var _modes: Array = []                # [node, its process mode] of what keeps moving while the game is paused
var _hidden: Array[CanvasLayer] = []
var _panel: PanelContainer
var _name: Label
var _text: Label
var _photo: SpeakerPhoto
var _more: Label
var _black: ColorRect
var _bars: Array[ColorRect] = []
var _skip: Button
var _channel: Label
var _pressed: Dictionary = {}
var _skip_armed := false          # pause / Esc went down in this scene; it skips when let go

static func play(parent: Node, what: Array, who: Dictionary = {}, places: Array = [], on_cue: Callable = Callable()) -> TalkScene:
	var t := TalkScene.new()
	t.lines = what
	t.actors = who
	t.stage = places
	t.cue = on_cue
	parent.add_child(t)
	return t

func _ready() -> void:
	layer = 55
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("talk_scene")
	# Only the opening runs continuously. Every later conversation remains tap-paced.
	_opening = lines.has(["@", "offer_time"]) and lines.has(["@", "pose DEXTER Crouch_Idle"])
	_was_paused = get_tree().paused
	if fast:
		_set_stage()
		for l in lines:
			if l[0] == "@":
				_cue(l[1])
		_end.call_deferred()
		return
	get_tree().paused = true
	Music.duck(true)
	get_tree().call_group("hud", "push_modal", self)
	for g in ["hud", "touch_controls", "hub_ui"]:
		for n in get_tree().get_nodes_in_group(g):
			if n is CanvasLayer and (n as CanvasLayer).visible:
				(n as CanvasLayer).visible = false
				_hidden.append(n)
	for k in actors:
		_keep_moving(actors[k])
		_stow_weapon(actors[k], true)
	_build()
	_old_cam = get_viewport().get_camera_3d()
	if not actors.is_empty():
		_cam = Camera3D.new()
		_cam.fov = 38.0
		add_child(_cam)
		_cam.current = true
		var key := OmniLight3D.new()          # a soft light by the lens: faces can be read in the darkest street
		key.light_color = Color(1.0, 0.90, 0.80)
		key.light_energy = 0.8
		key.omni_range = 4.6
		key.shadow_enabled = false
		_cam.add_child(key)
		key.position = Vector3(0.7, 0.5, 0.1)
	_set_stage()
	_next()

func _keep_moving(n: Node3D) -> void:
	if not is_instance_valid(n):
		return
	for a in n.find_children("*", "AnimationPlayer", true, false):
		_modes.append([a, a.process_mode])
		a.process_mode = Node.PROCESS_MODE_ALWAYS

## Nobody talks with a sword across the frame (D07). Put back exactly as it was.
var _stowed: Array = []

func _stow_weapon(n: Variant, hide_it: bool) -> void:
	if not hide_it:
		for w in _stowed:
			if is_instance_valid(w):
				(w as Node3D).visible = true
		_stowed.clear()
		return
	if not is_instance_valid(n) or not ("visual" in n) or not (n.get("visual") is PlayerVisual):
		return
	var w: Node3D = (n.get("visual") as PlayerVisual).weapon_node
	if w != null and w.visible:
		w.visible = false
		_stowed.append(w)

## Any figure, any clip: Player, enemy, townsperson or a bare visual.
static func pose(n: Node3D, clip: StringName) -> void:
	if not is_instance_valid(n):
		return
	if n is HubNpc:
		(n as HubNpc).play_clip(clip)
	elif n is PlayerVisual:
		(n as PlayerVisual).play(clip, 1.0, 0.25)
	elif "visual" in n and n.get("visual") is PlayerVisual:
		(n.get("visual") as PlayerVisual).play(clip, 1.0, 0.25)

func _set_stage() -> void:
	for k in actors:                    # nobody is caught in the middle of a jump
		if actors[k] is Player:
			pose(actors[k], &"Idle")
	for s in stage:
		var n := s[0] as Node3D
		if not is_instance_valid(n):
			continue
		n.global_position = s[1]
		if "velocity" in n:
			n.set("velocity", Vector3.ZERO)
		var d: Vector3 = s[2] - s[1]
		if n is Player:
			(n as Player).snap_face(d)
			(n as Player).visual.play(&"Idle")
		elif n is HubNpc:
			(n as HubNpc).face_point(s[2])
		elif n is Clocker:
			(n as Clocker).pivot.rotation.y = atan2(-d.x, -d.z)
			(n as Clocker).visual.play(&"Idle")
		elif n is PlayerVisual:
			n.rotation.y = atan2(-d.x, -d.z)
			(n as PlayerVisual).play(&"Idle")

func _build() -> void:
	for top in [true, false]:
		var b := ColorRect.new()
		b.color = Color(Ui.INK, 0.96)
		b.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		b.offset_bottom = BAR if top else 0.0
		b.offset_top = 0.0 if top else -BAR
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(b)
		_bars.append(b)
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_bottom = -BAR - 14.0
	_panel.custom_minimum_size = Vector2(850, 100)
	var box := TicketBox.make(TicketBox.Kind.SLANT, Color(Ui.INK, 0.93), Color(Ui.PAPER, 0.16), Ui.TIME, Vector2(26, 12))
	_panel.add_theme_stylebox_override("panel", box)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_panel.add_child(row)
	_photo = SpeakerPhoto.new()
	_photo.custom_minimum_size = Vector2(64, 64)
	_photo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_photo)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(col)
	_name = Ui.label("", 19, Ui.TIME, true)
	col.add_child(_name)
	_text = Ui.label("", 26, Ui.PAPER)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(660, 57)
	col.add_child(_text)
	_more = Ui.label(">", 22, Ui.BRASS, true)
	_more.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(_more)
	_channel = Ui.label("CITY / CONVERSATION", 17, Ui.BRASS, true)
	_channel.position = Vector2(28, 16)
	_channel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_channel)
	_skip = Button.new()
	_skip.text = "SKIP"
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_skip.offset_right = -22
	_skip.offset_top = 9
	_skip.custom_minimum_size = Vector2(124, 56)
	_skip.pressed.connect(skip)
	add_child(_skip)
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	create_tween().tween_property(_black, "color:a", 0.0, FADE_S)

func _cue(what: String) -> void:
	if what.begins_with("hold "):
		_hold = float(what.trim_prefix("hold "))
	elif what.begins_with("look "):
		_shoot(what.trim_prefix("look "))
	elif what == "wide":
		_wide()
	elif what == "offer_time":
		_offer_time()
	elif what.begins_with("pose "):
		pose(actors.get(what.get_slice(" ", 1)), StringName(what.get_slice(" ", 2)))
	elif what.begins_with("sound "):
		Ambience.sound(what.trim_prefix("sound "))
	elif cue.is_valid():
		cue.call(what)

## An authored wake-scene action in the real market, not a caption describing it.
## This is cosmetic: TimeDebt/save values and encounter state are untouched.
func _wrist(n: Node3D, side: String) -> Vector3:
	var sk := n.find_child("Skeleton3D",true,false) as Skeleton3D
	if sk != null:
		var b := sk.find_bone("DEF-hand." + side)
		if b >= 0: return sk.global_transform * sk.get_bone_global_pose(b).origin
	return n.global_position + Vector3(0,0.85,0)

func _offer_time() -> void:
	if fast or not is_instance_valid(actors.get("ITO")) or not is_instance_valid(actors.get("DEXTER")):
		return
	var ito := actors["ITO"] as Node3D
	var dex := actors["DEXTER"] as Node3D
	pose(ito,&"Interact")
	_wide()
	var bowl := MeshInstance3D.new()
	bowl.name = "OfferBowl"
	var bm := CylinderMesh.new()
	bm.top_radius = 0.15
	bm.bottom_radius = 0.115
	bm.height = 0.085
	var ceramic := StandardMaterial3D.new()
	ceramic.albedo_color = Color(0.43,0.22,0.14)
	ceramic.roughness = 0.74
	bm.material = ceramic
	bowl.mesh = bm
	add_child(bowl)
	bowl.global_position = _wrist(ito,"R")
	var soup := MeshInstance3D.new()
	var liquid := CylinderMesh.new()
	liquid.top_radius = 0.129
	liquid.bottom_radius = 0.129
	liquid.height = 0.012
	var broth := StandardMaterial3D.new()
	broth.albedo_color = Color(0.69,0.44,0.20)
	liquid.material = broth
	soup.mesh = liquid
	bowl.add_child(soup)
	soup.position.y = 0.047
	var drop := dex.global_position.lerp(ito.global_position,0.22) + Vector3.UP*0.10
	var orb := MeshInstance3D.new()
	orb.name = "OfferPulse"
	var pulse := SphereMesh.new()
	pulse.radius = 0.07
	pulse.height = 0.14
	var tint := StandardMaterial3D.new()
	tint.albedo_color = Color(0.32,0.78,0.85)
	tint.emission_enabled = true
	tint.emission = tint.albedo_color
	tint.emission_energy_multiplier = 0.65
	pulse.material = tint
	orb.mesh = pulse
	add_child(orb)
	orb.visible = false
	# A low insert keeps the drop and the handoff clear of both letterbox bars.
	var centre := drop.lerp(_wrist(ito,"L").lerp(_wrist(dex,"L"), 0.5), 0.6)
	var lens := (_from - centre).normalized()
	_from = centre + lens * maxf(2.25, dex.global_position.distance_to(ito.global_position) * 1.12)
	_look = centre
	_drift = -lens * 0.18
	_place()
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(bowl,"global_position",drop,0.68).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		if is_instance_valid(orb): orb.visible = true
		Ambience.sound("give"))
	tw.tween_method(func(k: float) -> void:
		if not is_instance_valid(ito) or not is_instance_valid(dex) or not is_instance_valid(orb): return
		orb.global_position = _wrist(ito,"L").lerp(_wrist(dex,"L"),k) + Vector3.UP*sin(k*PI)*0.14,0.0,1.0,0.95)
	tw.tween_callback(func() -> void:
		if is_instance_valid(orb): orb.queue_free())

func _next() -> void:
	index += 1
	while index < lines.size() and lines[index][0] == "@":
		_cue(lines[index][1])
		index += 1
		if _hold > 0.0:
			_panel.visible = false
			index -= 1               # come back here when the pause is over
			return
	if index >= lines.size():
		_end()
		return
	var who: String = lines[index][0]
	_panel.visible = true
	_name.text = who
	_channel.text = "WRIST / SIGNAL" if who != "" and not actors.has(who) else "CITY / CONVERSATION"
	_channel.add_theme_color_override("font_color", Ui.voice(who) if who != "" else Ui.BRASS)
	_name.visible = who != ""
	_name.add_theme_color_override("font_color", Ui.voice(who))
	(_panel.get_theme_stylebox("panel") as TicketBox).accent = Ui.voice(who) if who != "" else Ui.DIM
	_text.text = StoryData.with_keys(lines[index][1])
	_text.add_theme_color_override("font_color", Ui.PAPER if who != "" else Ui.DIM.lightened(0.25))
	_text.visible_characters = 0
	_typed = 0.0
	if _opening:
		_reading_left = 0.74 + _text.text.length() * 0.046
		_typed = float(_text.text.length())
		_text.visible_characters = -1
	_photo.show_who(who)
	if who != "" and not actors.has(who) and who != _on_air:      # somebody comes on the radio
		Ambience.sound("radio")
	if who != "":
		_on_air = who if not actors.has(who) else ""
	for k in actors:
		if actors[k] is HubNpc and is_instance_valid(actors[k]):
			(actors[k] as HubNpc).play_clip(&"Idle_Talking" if k == who else &"Idle")
	_shoot(who)

# ---------- the camera ----------
static func head_of(n: Node3D) -> Vector3:
	var sk := n.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk != null:
		var b := sk.find_bone("DEF-head")
		if b >= 0:
			return sk.global_transform * sk.get_bone_global_pose(b).origin + Vector3(0, 0.08, 0)
	return n.global_position + Vector3(0, 1.6, 0)

func _shoot(who: String) -> void:
	if _cam == null:
		return
	if who == "" and _shot_set:       # narration: stay where we are
		return
	_shot_set = true
	if not actors.has(who) or not is_instance_valid(actors[who]):
		_voices += 1
		if actors.has("DEXTER") and is_instance_valid(actors["DEXTER"]) and _last_face != "DEXTER":
			_shoot("DEXTER")
		elif _last_face == "" or not actors.has(_last_face):       # a voice: watch whoever is listening
			_shoot("DEXTER" if actors.has("DEXTER") else actors.keys()[0])   # never frame a bystander for him (D06)
		elif _voices % 3 == 0:                                   # radio takes us to a contextual wide, not a reversed axis
			_wide()
		return
	if who == _last_face:
		return
	_cam.fov = 40.0
	var me := actors[who] as Node3D
	var head := head_of(me)
	var other := head + Vector3(0, 0, 3)
	var k := head_height(me)
	var best := INF
	for n in actors:                 # he looks at the person spoken to before, or at the nearest one
		if n == who or not is_instance_valid(actors[n]):
			continue
		var h := head_of(actors[n])
		var d := h.distance_to(head) - (100.0 if n == _last_face else 0.0)
		if d < best:
			best = d
			other = h
	if best == INF:
		var f := me.global_basis.z * (1.0 if me is HubNpc else -1.0)
		if me is Player:
			f = (me as Player).facing
		elif me is Clocker:
			f = (me as Clocker).facing()
		other = head + f * 3.0
	if not _side.has(who):           # everybody keeps his side of the picture
		_side[who] = 0.52 if _side.size() % 2 == 0 else -0.52
	var dir := Vector3(other.x - head.x, 0, other.z - head.z)
	dir = (dir.normalized() if dir.length() > 0.05 else Vector3.BACK).rotated(Vector3.UP, _side[who])
	var dist := 1.95 * k
	var space := _cam.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(head, head + dir * (dist + 0.3), CombatConsts.L_WORLD)
	if me is CollisionObject3D:
		q.exclude = [(me as CollisionObject3D).get_rid()]
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		dist = maxf(head.distance_to(hit["position"]) - 0.3, 0.75)
	_last_face = who
	_from = head + dir * dist + Vector3(0, 0.04 * k, 0)
	# the face sits in the upper third, the words below it
	# Scale headroom with the collision-shortened lens distance.
	_look = head - Vector3(0, minf(0.24 * k, dist * 0.125), 0)
	_drift = (head - _from) * 0.10
	_shot_t = 0.0
	_place()

static func head_height(n: Node3D) -> float:
	return clampf((head_of(n).y - n.global_position.y) / 1.62, 0.6, 2.2)

func _wide() -> void:
	if _cam == null or actors.is_empty():
		return
	_cam.fov = 48.0
	var mid := Vector3.ZERO
	for n in actors:
		mid += head_of(actors[n])
	mid /= actors.size()
	var far := 2.2
	var line := Vector3.RIGHT
	for n in actors:
		var d := head_of(actors[n]) - mid
		if d.length() > far - 1.4:
			far = d.length() + 1.4
			line = Vector3(d.x, 0, d.z).normalized()
	_last_face = ""
	_shot_set = true
	_from = mid + line.rotated(Vector3.UP, PI / 2) * far * 1.7 + Vector3(0, 0.5, 0)
	_look = mid - Vector3(0, 0.4, 0)
	_drift = line * 0.3
	_shot_t = 0.0
	_place()

func _place() -> void:
	var p := _from + _drift * (1.0 - exp(-_shot_t * 0.35))
	if p.distance_to(_look) > 0.05:
		_cam.look_at_from_position(p, _look, Vector3.UP)

func _process(delta: float) -> void:
	if done or fast:
		return
	_shot_t += delta
	if _cam != null:
		_place()
	if _hold > 0.0:
		_hold -= delta
		if _hold <= 0.0:
			_hold = 0.0
			_next()
		return
	_typed += delta * CHARS_PER_S
	_text.visible_characters = int(_typed)
	var typing := _typed < _text.text.length()
	if _opening and _pressed.is_empty():
		_reading_left -= delta
		if _reading_left <= 0.0:
			_next()
			return
	_photo.talking = typing
	_more.modulate.a = 0.0 if typing else 0.55 + 0.45 * sin(_shot_t * 5.0)

## One tap: the whole line at once, or the next line.
func advance() -> void:
	if done or _hold > 0.0:
		return
	if _typed < _text.text.length():
		_typed = _text.text.length()
	else:
		Sfx.play(self, "tick")
		_next()

func skip() -> void:
	if done:
		return
	for i in range(maxi(index + (1 if _hold > 0.0 else 0), 0), lines.size()):       # nothing that happens in the scene is lost
		if lines[i][0] == "@" and i > index and not String(lines[i][1]).begins_with("hold") and cue.is_valid():
			cue.call(lines[i][1])
	_end()

func _input(event: InputEvent) -> void:
	if done or fast:
		return
	if event is InputEventMouseMotion or event is InputEventScreenDrag or (event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION):
		return
	if _skip != null and (event is InputEventMouseButton or event is InputEventScreenTouch) and _skip.get_global_rect().grow(10).has_point(event.position):
		return
	if event.is_action("pause") or (event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		if event.is_pressed():
			_skip_armed = _skip_armed or not event.is_echo()
		elif _skip_armed:            # on release, so the key is not still down when the game goes on
			skip()
		return
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventScreenTouch or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		var id := event.get_class() + event.as_text().trim_suffix(" (Physical)")
		if event is InputEventScreenTouch:
			id = "touch%d" % (event as InputEventScreenTouch).index
		elif event is InputEventMouseButton:
			id = "mouse%d" % (event as InputEventMouseButton).button_index
		if event.is_pressed():
			if not event.is_echo():
				_pressed[id] = true
		elif _pressed.erase(id):         # acts when the finger comes up, so nothing is held when the game goes on
			advance()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_pressed.clear()
		_skip_armed = false

func _end() -> void:
	if done:
		return
	done = true
	if not fast:
		Music.duck(false)
		for m in _modes:
			if is_instance_valid(m[0]):
				m[0].process_mode = m[1]
		for k in actors:
			_stow_weapon(actors[k], false)
		for h in _hidden:
			if is_instance_valid(h):
				h.visible = true
		get_tree().call_group("hud", "pop_modal", self)
		if is_instance_valid(_old_cam):
			_old_cam.current = true
	get_tree().paused = _was_paused
	finished.emit()
	queue_free()
