class_name Music
extends Node
## Original soundtrack: two phase-aligned stems for each combat act and every
## story film. The persistent player crossfades only when the scene changes;
## caption beats mix stems instead of interrupting/starting the composition.
const DIR := "res://assets/audio/music/%s.ogg"
const LAYERED: Array[String] = ["market", "tide", "row", "tower"]
const FADE_S := 1.2
const DUCK_DB := -8.0
const SILENCE_DB := -80.0
## [base gain, lift gain, fade seconds] at story beats. Unlisted captions retain
## the preceding mix; advancing or skipping is deterministic. Big climaxes are
## separated by real reductions in musical intensity, not a second constant bed.
const FILM_CUES := {
	"prologue": {0: [-6.0, -35.0, 0.8], 2: [-3.0, -13.0, 1.1], 3: [-2.0, -1.0, 0.65], 4: [-22.0, -54.0, 0.2], 5: [-9.0, -35.0, 1.8]},
	"memory_m1": {0: [-9.0, -55.0, 1.0], 2: [-5.0, -25.0, 1.4], 6: [-2.0, -9.0, 1.6], 8: [-9.0, -34.0, 0.75], 10: [-3.0, -5.0, 1.8]},
	"memory_m2": {0: [-3.0, -24.0, 0.9], 1: [-2.0, -5.0, 0.55], 2: [-6.0, -20.0, 0.6], 4: [-1.0, -7.0, 0.9]},
	"memory_m3": {0: [-7.0, -42.0, 1.0], 1: [-9.0, -28.0, 1.1], 4: [-4.0, -15.0, 1.5], 6: [-19.0, -50.0, 0.35], 7: [-1.0, -2.0, 0.75]},
	"memory_workshop": {0: [-5.0, -30.0, 0.9], 1: [-7.0, -18.0, 0.7], 3: [-4.0, -9.0, 0.8], 4: [-1.0, -3.0, 0.5], 5: [-5.0, -20.0, 1.5]},
	"memory_plan": {0: [-7.0, -45.0, 1.1], 2: [-5.0, -19.0, 1.0], 5: [-9.0, -40.0, 0.9], 10: [-2.0, -9.0, 1.4], 11: [-2.0, -4.0, 0.8], 12: [-1.0, -1.0, 0.35], 13: [-20.0, -52.0, 0.25]},
	"ending_city": {0: [-4.0, -17.0, 1.1], 1: [-2.0, -8.0, 1.4], 3: [-3.0, -5.0, 1.6], 4: [-10.0, -34.0, 0.9], 5: [-1.0, -3.0, 1.8]},
	"ending_table": {0: [-8.0, -40.0, 1.2], 4: [-6.0, -24.0, 1.4], 6: [-4.0, -15.0, 1.0], 9: [-8.0, -40.0, 1.0], 12: [-3.0, -8.0, 1.7], 13: [-2.0, -4.0, 1.4]},
	"ending_extra": {0: [-8.0, -42.0, 1.2], 2: [-6.0, -23.0, 1.3], 4: [-3.0, -8.0, 1.5], 6: [-10.0, -38.0, 0.9], 8: [-2.0, -5.0, 1.2]}
}
static var me: Music
var track: String = ""
var fighting: bool = false
var _calm: AudioStreamPlayer
var _drums: AudioStreamPlayer
var _before: String = ""
var _before_fighting: bool = false
var _before_duck: float = 0.0
var _scene_active: bool = false
var _film_id: String = ""
var _film_mix: Vector2 = Vector2(-6.0, -40.0)
var _film_idx: int = -1
var _duck: float = 0.0
var _start_serial: int = 0
var _retiring: Array[int] = []

static func _node() -> Music:
	if me == null or not is_instance_valid(me):
		me = Music.new()
		me.name = "Music"
		me.process_mode = Node.PROCESS_MODE_ALWAYS
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(me)
	return me

static func play(what: String) -> void:
	var m := _node()
	# An ordinary scene transition supersedes any stale cinematic owner.
	m._scene_active = false
	m._before = ""
	m._film_id = ""
	m._film_idx = -1
	m._start(what)

static func fight(on: bool) -> void:
	var m := _node()
	if m._scene_active:
		m._before_fighting = on
		return
	if m.fighting != on:
		m.fighting = on
		m._apply_mix(0.45 if on else 2.5)

## Capture the preceding music even if it was deliberately silent.
func _remember_scene() -> void:
	if not _scene_active:
		_before = track
		_before_fighting = fighting
		_before_duck = _duck
		_scene_active = true
	_duck = 0.0

## Legacy temporary music cue (kept for existing callers and tests).
static func scene(what: String) -> void:
	var m := _node()
	m._remember_scene()
	m._film_id = ""
	m._film_idx = -1
	m._start(what)

static func scene_over() -> void:
	var m := _node()
	if not m._scene_active:
		return
	var b := m._before
	var was_fighting := m._before_fighting
	m._duck = m._before_duck
	m._scene_active = false
	m._before = ""
	m._film_id = ""
	m._film_idx = -1
	m._start(b)
	m.fighting = was_fighting
	m._apply_mix(FADE_S)

## Begin a film, then send the original caption index when its story beat starts.
## Unknown legacy films keep the original generic memory music.
static func film(film_id: String) -> void:
	var m := _node()
	m._remember_scene()
	m._film_id = film_id if FILM_CUES.has(film_id) else ""
	m._film_idx = -1
	if m._film_id == "":
		m._start("memory")
		return
	var first: Array = FILM_CUES[film_id][0]
	m._film_mix = Vector2(first[0], first[1])
	m._start("film_" + film_id)

static func film_beat(index: int) -> void:
	var m := _node()
	if m._film_id == "" or index == m._film_idx:
		return
	m._film_idx = index
	var marks: Dictionary = FILM_CUES[m._film_id]
	var at := 0
	for n: int in marks:
		if n <= index and n >= at:
			at = n
	var cue: Array = marks[at]
	var target := Vector2(cue[0], cue[1])
	if not m._film_mix.is_equal_approx(target):
		m._film_mix = target
		m._apply_mix(cue[2])

static func film_over() -> void:
	scene_over()

## Dialogue now ducks BOTH stems: drums never drown out a conversation.
static func duck(on: bool) -> void:
	var m := _node()
	m._duck = DUCK_DB if on else 0.0
	m._apply_mix(0.28 if on else 0.85)

static func bus(n: String) -> int:
	var i := AudioServer.get_bus_index(n)
	if i < 0:
		i = AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, n)
	return i

## Leave the game. A sound still playing at quit keeps its stream loaded ("resources still in use at exit"): the mixer
## lets go of a playback a few mixes after stop(), so stop everything, give it that moment, then quit.
static func quit_game(tree: SceneTree) -> void:
	for p in tree.root.find_children("*", "AudioStreamPlayer", true, false) + tree.root.find_children("*", "AudioStreamPlayer3D", true, false):
		p.call("stop")
		p.set("stream", null)
	await tree.create_timer(0.25, true, false, true).timeout
	tree.quit()

## 0..10 from the pause menu.
static func set_volumes(music: float, sound: float) -> void:
	AudioServer.set_bus_volume_db(bus("Music"), linear_to_db(maxf(music / 10.0, 0.0001)))
	AudioServer.set_bus_volume_db(bus("Sound"), linear_to_db(maxf(sound / 10.0, 0.0001)))

func _targets() -> Vector2:
	var intended := _film_mix if _film_id != "" else Vector2(-2.0 if fighting else 0.0, -2.5 if fighting else SILENCE_DB)
	return Vector2(maxf(SILENCE_DB, intended.x + _duck), maxf(SILENCE_DB, intended.y + _duck))

func _apply_mix(secs: float) -> void:
	var target := _targets()
	_level(_calm, target.x, secs)
	_level(_drums, target.y, secs)

func _player(file: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var path := DIR % file
	if DisplayServer.get_name() != "headless" and ResourceLoader.exists(path):
		var s := load(path) as AudioStreamOggVorbis
		if s != null:
			s.loop = true
			p.stream = s
	bus("Music")
	p.bus = &"Music"
	p.volume_db = db
	add_child(p)
	return p

func _level(p: AudioStreamPlayer, db: float, secs: float) -> void:
	if p == null or not is_instance_valid(p):
		return
	if not is_inside_tree():
		p.volume_db = db
		return
	if p.has_meta("tw") and (p.get_meta("tw") as Tween).is_valid():
		(p.get_meta("tw") as Tween).kill()
	var t := p.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	p.set_meta("tw", t)
	# Linear-gain fade sounds much more natural than linear-dB interpolation.
	t.tween_method(func(k: float) -> void: p.volume_db = linear_to_db(maxf(k, 0.0001)), db_to_linear(p.volume_db), db_to_linear(db), secs)

func _retire(old: AudioStreamPlayer) -> void:
	if old == null or not is_instance_valid(old):
		return
	if not is_inside_tree():
		old.queue_free()
		return
	# Rapid skips across several films must not retain unbounded decoders.
	while _retiring.size() >= 2:
		var prior: int = _retiring.pop_front()
		if is_instance_id_valid(prior):
			(instance_from_id(prior) as AudioStreamPlayer).queue_free()
	var old_id := old.get_instance_id()
	_retiring.append(old_id)
	_level(old, SILENCE_DB, FADE_S)
	get_tree().create_timer(FADE_S + 0.1, true).timeout.connect(func() -> void:
		_retiring.erase(old_id)
		if is_instance_id_valid(old_id):
			(instance_from_id(old_id) as AudioStreamPlayer).queue_free())

func _start(what: String) -> void:
	if what == track:
		_apply_mix(0.5)
		return
	track = what
	_start_serial += 1
	fighting = false
	_retire(_calm)
	_retire(_drums)
	_calm = null
	_drums = null
	if what == "":
		return
	var film_track := what.begins_with("film_")
	var two := film_track or LAYERED.has(what)
	_calm = _player(what + ("_calm" if two else ""), SILENCE_DB)
	if two:
		_drums = _player(what + ("_lift" if film_track else "_fight"), SILENCE_DB)
	_go.call_deferred(_start_serial)

func _go(serial: int) -> void:
	if not is_inside_tree():
		await ready
	if serial != _start_serial:
		return
	# Same frame, phase-aligned; both run continuously even when inaudible.
	for p in [_calm, _drums]:
		if is_instance_valid(p) and p.stream != null:
			p.play()
	_apply_mix(FADE_S)
