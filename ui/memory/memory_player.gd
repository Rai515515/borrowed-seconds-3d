class_name MemoryPlayer
extends CanvasLayer
## Plays one memory: a vignette set in its own dark world (greyscale props + its one neon accent), a slow camera
## push, fade in and out. Tap or press any key / pad button for the next line; hold it (or press Esc) to skip the lot.
## Pauses the game while it runs and puts the pause state back after. Mission memories and the endings use it (StoryDirector).
## `captions` = [speaker, line] pairs; each stays long enough to read. With captions their lengths set the running time.
## Skipping happens on RELEASE, so no button is still held when the game resumes.
signal finished(skipped: bool)
const FADE_S := 0.8
const SKIP_GUARD_S := 0.4

@export var vignette: PackedScene
@export var extras: Script                       # optional Node3D script that adds pieces (e.g. the hands)
@export_range(10.0, 90.0) var duration_s: float = 12.0
@export var cam_from: Vector3 = Vector3(2.6, 2.1, 2.4)
@export var cam_to: Vector3 = Vector3(0.85, 1.42, 0.65)
@export var look_from: Vector3 = Vector3(0.0, 0.8, -0.2)
@export var look_to: Vector3 = Vector3(0.24, 0.80, -0.05)
@export var layout: String = ""                 # which set the `extras` script builds (StorySets)
## Cuts: [first caption, camera from, to, look from, to]. Empty = the one move above.
@export var shots: Array = []
## Visual-only beats retain timing and audio indices without printing stage directions.
@export var silent_beats: Array = []
var _direction: RefCounted
var _shade: TextureRect
var _film: String
const HOLD_S := 0.7
## Film -> what the place sounds like, and what is heard when a line comes up: {line number: sound}.
const HEARD := {
	"prologue": ["roofs", {2: "bell", 4: "tear", 5: "radio_lost"}],
	"memory_m1": ["archive", {2: "give"}],
	"memory_m2": ["morning", {0: "kite"}],
	"memory_m3": ["roofs", {6: "stamp", 7: "bell"}],
	"memory_workshop": ["fire", {0: "kite", 4: "dodge"}],
	"memory_plan": ["fire", {11: "vault", 12: "orb", 13: "tear"}],
	"ending_city": ["morning", {1: "give"}],
	"ending_table": ["morning", {6: "bowl"}],
	"ending_extra": ["archive", {4: "give"}],
}
var _starts: Array[float] = []      # when each caption begins
var _shown: int = -1
var _heard: Array = ["", {}]
var _held: float = 0.0
var _skip_on_release := false
var set_node: Node3D                # what `extras` built: gets caption_shown(i)

var captions: Array = []
var _cap: Label
var t := 0.0
var running := false
var _pressed: Dictionary = {}     # presses seen while playing, so a key held from before cannot skip
var _was_paused := false
var _was_3d_disabled := false
var _cam: Camera3D
var _fade: ColorRect
var _hint: Label
var _archive: Label
var _progress: Label

func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_film = scene_file_path.get_file().get_basename()
	if not captions.is_empty():
		duration_s = FADE_S
		for c in captions:
			_starts.append(duration_s)
			var letters := String(c[1]).length()
			if _film == "prologue":
				duration_s += 2.75 if silent_beats.has(_starts.size() - 1) else 0.80 + letters * 0.048
			else:
				duration_s += 1.9 + letters * 0.052
		# The prologue goes straight on to the wake scene: no extra black after it.
		duration_s += FADE_S if _film == "prologue" else FADE_S + 0.6
	_heard = HEARD.get(_film, ["", {}])
	Music.film(_film)
	Ambience.scene(_heard[0])
	_build()
	_direction = preload("res://ui/memory/film_direction.gd").new(_film, set_node)
	_was_paused = get_tree().paused
	_was_3d_disabled = get_viewport().disable_3d
	# A queued old film must not restore the viewport or unpause its successor.
	var prior: MemoryPlayer = get_viewport().get_meta(&"bs9_film_owner", null) as MemoryPlayer if get_viewport().has_meta(&"bs9_film_owner") else null
	if is_instance_valid(prior) and prior.is_queued_for_deletion():
		_was_3d_disabled = prior._was_3d_disabled
		_was_paused = prior._was_paused
	get_viewport().set_meta(&"bs9_film_owner", self)
	get_viewport().disable_3d = true
	get_tree().paused = true
	get_tree().call_group("hud", "push_modal", self)
	running = true
	_update()

func _build() -> void:
	var box := SubViewportContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale = get_viewport().scaling_3d_scale
	view.msaa_3d = get_viewport().msaa_3d        # smooth edges, like the game
	box.add_child(view)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.015, 0.015)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.5, 0.5)
	env.ambient_light_energy = 0.42
	env.glow_enabled = false
	# Filmic shoulder retains detail in bright stalls and metal without flattening black levels.
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.04
	env.tonemap_white = 3.2
	var we := WorldEnvironment.new()
	we.environment = env
	view.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 0.62
	sun.light_color = Color(0.94, 0.90, 0.84)
	view.add_child(sun)
	if vignette != null:
		var base := vignette.instantiate() as Node3D
		view.add_child(base)
		if extras != null:
			set_node = _extra()
			base.add_child(set_node)
	elif extras != null:
		set_node = _extra()
		view.add_child(set_node)
	if set_node != null and "sky" in set_node:
		env.background_color = set_node.get("sky")
	_cam = Camera3D.new()
	_cam.fov = 45.0
	_cam.near = 0.07
	_cam.far = 180.0
	view.add_child(_cam)
	_cam.current = true
	# A restrained lens-side fill makes faces readable without a hard white flash.
	var fill := OmniLight3D.new()
	fill.light_color = Color(1.0, 0.91, 0.82)
	fill.light_energy = 0.48
	fill.omni_range = 5.5
	fill.position = Vector3(0.65, 0.45, -0.35)
	_cam.add_child(fill)
	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color.BLACK
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_fade)
	if not captions.is_empty():
		var shade := TextureRect.new()
		_shade = shade             # the words must be readable over a bright picture
		var g := GradientTexture2D.new()
		g.gradient = Gradient.new()
		g.gradient.set_color(0, Color(0.01, 0.01, 0.03, 0.0))
		g.gradient.set_color(1, Color(0.01, 0.01, 0.03, 0.88))
		g.fill_to = Vector2(0, 1)
		shade.texture = g
		shade.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		shade.offset_top = -208
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shade.stretch_mode = TextureRect.STRETCH_SCALE
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(shade)
		move_child(shade, _fade.get_index())
	_cap = Label.new()
	_cap.add_theme_font_size_override("font_size", 32)   # read on a phone (D09)
	_cap.add_theme_constant_override("outline_size", 8)
	_cap.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cap.add_theme_constant_override("line_spacing", 4)
	_cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_cap.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_cap.offset_left = 108
	_cap.offset_right = -108
	_cap.offset_bottom = -55
	add_child(_cap)
	# The story is unchanged; the overlay uses the same etched ledger plates
	# as dialogue and menus and never reveals a future plot event.
	var film := scene_file_path.get_file().get_basename()
	var heading := "CITY / RECORD" if film == "prologue" else ("LEDGER / AFTERWORD" if film.begins_with("ending") else "MEMORY / ARCHIVE")
	_archive = Ui.label(heading, 17, Ui.BRASS, true)
	Ui.plate(_archive, Ui.BRASS)
	_archive.position = Vector2(26, 20)
	_archive.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_archive)
	_progress = Ui.label("", 15, Ui.DIM, true)
	_progress.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_progress.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_progress.offset_left = 26
	_progress.offset_bottom = -12
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_progress)
	var hint := Label.new()
	_hint = hint
	hint.text = "tap / key: next    hold / Esc: skip"
	hint.add_theme_font_size_override("font_size", 20)
	hint.modulate = Color(1, 1, 1, 0.5)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_right = -20
	hint.offset_bottom = -12
	add_child(hint)

func _extra() -> Node3D:
	var e := extras.new() as Node3D
	if layout != "":
		e.set("layout", layout)
	return e

func _process(delta: float) -> void:
	if not running:
		return
	if not _pressed.is_empty():
		_held += delta
		if _held >= HOLD_S:
			_skip_on_release = true
			_hint.text = "release to skip"
	t = minf(t + delta, duration_s)
	if t >= duration_s and _pressed.is_empty():
		_end(false)
		return
	_update()

func _line_now() -> int:
	var i := -1
	for k in _starts.size():
		if t >= _starts[k]:
			i = k
	return i

func _update() -> void:
	var a := 0.0
	var b := duration_s
	var cam := [0, cam_from, cam_to, look_from, look_to]
	for sh in shots:
		if sh[0] == 0 or (_starts.size() > sh[0] and t >= _starts[sh[0]]):
			cam = sh
			a = _starts[sh[0]] if sh[0] > 0 else 0.0
		elif _starts.size() > sh[0]:
			b = _starts[sh[0]]
			break
	var k := clampf((t - a) / maxf(b - a, 0.1), 0.0, 1.0)
	# A gentle dolly, not the same constant ease-in/ease-out for every camera.
	k = lerpf(k, smoothstep(0.0, 1.0, k), 0.36)
	_cam.fov = float(cam[5]) if cam.size() >= 6 else 45.0
	_cam.look_at_from_position((cam[1] as Vector3).lerp(cam[2], k), (cam[3] as Vector3).lerp(cam[4], k), Vector3.UP)
	var i := _line_now()
	if _film == "prologue" and i >= 0:
		_opening_camera(i, clampf((t - _starts[i]) / maxf(b - _starts[i], 0.1), 0.0, 1.0))
	if i != _shown and i >= 0:
		_shown = i
		var line: Array = captions[i]
		_cap.text = "" if silent_beats.has(i) else (line[1] if line[0] == "" else "%s\n%s" % [line[0], line[1]])
		_cap.visible = not silent_beats.has(i)
		if _shade != null:
			_shade.visible = _cap.visible
		Music.film_beat(i)
		_cap.add_theme_color_override("font_color", Ui.voice(line[0]) if line[0] != "" else Ui.PAPER)
		if _heard[1].has(i):
			Ambience.sound(_heard[1][i])
		if set_node != null and set_node.has_method("caption_shown"):
			set_node.caption_shown(i)
		if _direction != null:
			_direction.call("beat", i, String(line[0]))
	if _direction != null and i >= 0:
		var end_at := _starts[i + 1] if i + 1 < _starts.size() else duration_s - FADE_S
		_direction.call("tick", i, clampf((t - _starts[i]) / maxf(end_at - _starts[i], 0.1), 0.0, 1.0))
	_fade.color.a = 1.0 - clampf(minf(t, duration_s - t) / FADE_S, 0.0, 1.0)
	_cap.modulate.a = 1.0 - _fade.color.a
	_archive.modulate.a = _cap.modulate.a * (1.0 - smoothstep(3.0, 5.0, t))
	_progress.modulate.a = _cap.modulate.a
	if not captions.is_empty():
		_progress.text = "RECORD  %02d / %02d" % [maxi(_shown + 1, 1), captions.size()]

## These two photographed actions use the actor clock directly, avoiding drift
## between a smoothed camera and the linear rooftop sprint.
func _opening_camera(i: int, u: float) -> void:
	if i == 3:
		var runner := Vector3(400, 0, lerpf(4.0, -34.0, u))
		var lead := smoothstep(0.0, 1.0, u)
		var eye := runner + Vector3(lerpf(-1.35, -0.69, lead), lerpf(1.16, 1.95, lead), lerpf(3.55, 3.10, lead))
		_cam.fov = lerpf(49.0, 53.0, lead)
		_cam.look_at_from_position(eye, runner + Vector3(0.0, 1.0, -0.53), Vector3.UP)
	elif i == 4:
		# Contact at 0.70 s motivates the reverse cut. Follow the collapse.
		var elapsed := t - _starts[i]
		if elapsed < 0.70:
			_cam.fov = 40.0
			_cam.look_at_from_position(Vector3(201.35, 1.86, 0.18), Vector3(200, 1.26, -2.34), Vector3.UP)
		else:
			var fall := smoothstep(0.70, 1.88, elapsed)
			_cam.fov = 48.0
			_cam.look_at_from_position(Vector3(202.9, 1.34, 0.78), Vector3(200, lerpf(1.18,0.64,fall), -1.46), Vector3.UP)

## The next line, or the end when this was the last.
func advance() -> void:
	var i := _line_now()
	if i + 1 < _starts.size():
		t = _starts[i + 1]
		_update()
	else:
		_end(true)

func _input(event: InputEvent) -> void:
	if not running:
		return
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventScreenTouch or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		var id := "%s:%d:%d" % [event.get_class(), event.device, _index_of(event)]
		if event.is_pressed():
			if t >= SKIP_GUARD_S and not event.is_echo():
				_pressed[id] = true
				if event is InputEventKey and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE):
					_skip_on_release = true
					_hint.text = "release to skip"
		elif _pressed.has(id):
			_pressed.erase(id)
			# Finish only once the last tracked button is released. Otherwise a held
			# attack, movement key or touch can spill directly into resumed gameplay.
			if not _pressed.is_empty():
				return
			_held = 0.0
			if _skip_on_release:
				_end(true)
			elif t >= duration_s:
				_end(false)
			else:
				advance()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and running:
		# Browser/tab focus loss may swallow the corresponding key-up event.
		_pressed.clear()
		_held = 0.0
		_skip_on_release = false
		_hint.text = "tap / key: next    hold / Esc: skip"

func _index_of(event: InputEvent) -> int:
	if event is InputEventKey:
		return event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).index
	if event is InputEventMouseButton:
		return (event as InputEventMouseButton).button_index
	return (event as InputEventJoypadButton).button_index

func _end(skipped: bool) -> void:
	if not running:
		return
	running = false
	get_tree().call_group("hud", "pop_modal", self)
	get_tree().paused = _was_paused
	get_viewport().disable_3d = _was_3d_disabled
	Music.film_over()
	finished.emit(skipped)
	queue_free()

func _exit_tree() -> void:
	if not is_instance_valid(get_viewport()):
		return
	if not get_viewport().has_meta(&"bs9_film_owner") or get_viewport().get_meta(&"bs9_film_owner") != self:
		return
	get_viewport().remove_meta(&"bs9_film_owner")
	if running:
		get_viewport().disable_3d = _was_3d_disabled
		get_tree().paused = _was_paused
		get_tree().call_group("hud", "pop_modal", self)
		Music.film_over()
