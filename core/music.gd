class_name Music
extends Node
## The soundtrack (assets/audio/music, made by tools/music/make_music.py). No autoload: the first play() hangs one node on the root,
## and it lives through scene changes. Act tracks have two layers that run together: calm always, fight() fades the drums in.
const DIR := "res://assets/audio/music/%s.ogg"
const LAYERED: Array[String] = ["market", "tide", "row", "tower"]
const FADE_S := 1.2
const DUCK_DB := -7.0
static var me: Music
var track: String = ""
var fighting: bool = false
var _calm: AudioStreamPlayer
var _drums: AudioStreamPlayer
var _before: String = ""             # what played before a memory
var _duck: float = 0.0
var _start_serial: int = 0

static func _node() -> Music:
	if me == null or not is_instance_valid(me):
		me = Music.new()
		me.name = "Music"
		me.process_mode = Node.PROCESS_MODE_ALWAYS
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(me)
	return me

static func play(what: String) -> void:
	_node()._start(what)

static func fight(on: bool) -> void:
	var m := _node()
	if m.fighting != on:
		m.fighting = on
		m._level(m._drums, 0.0 if on else -60.0, 0.35 if on else 2.5)

## A memory or a film: its own music, then back.
static func scene(what: String) -> void:
	var m := _node()
	if m._before == "":
		m._before = m.track
	m._start(what)

static func scene_over() -> void:
	var m := _node()
	if m._before != "":
		var b := m._before
		m._before = ""
		m._start(b)

## Somebody is talking: a little quieter.
static func duck(on: bool) -> void:
	var m := _node()
	m._duck = DUCK_DB if on else 0.0
	m._level(m._calm, m._duck, 0.5)

static func bus(n: String) -> int:
	var i := AudioServer.get_bus_index(n)
	if i < 0:
		i = AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, n)
	return i

## 0..10 from the pause menu.
static func set_volumes(music: float, sound: float) -> void:
	AudioServer.set_bus_volume_db(bus("Music"), linear_to_db(maxf(music / 10.0, 0.0001)))
	AudioServer.set_bus_volume_db(bus("Sound"), linear_to_db(maxf(sound / 10.0, 0.0001)))

func _player(file: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var path := DIR % file
	if DisplayServer.get_name() != "headless" and ResourceLoader.exists(path):
		var s := load(path) as AudioStreamOggVorbis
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
	var t := p.create_tween()        # dies with its player
	p.set_meta("tw", t)
	t.tween_method(func(k: float) -> void: p.volume_db = linear_to_db(maxf(k, 0.0001)), db_to_linear(p.volume_db), db_to_linear(db), secs)

func _start(what: String) -> void:
	if what == track:
		return
	track = what
	_start_serial += 1
	fighting = false
	for old in [_calm, _drums]:
		if old != null and is_instance_valid(old):
			_level(old, -80.0, FADE_S)
			if is_inside_tree():
				get_tree().create_timer(FADE_S + 0.1, true).timeout.connect(old.queue_free)
			else:
				old.queue_free()
	_calm = null
	_drums = null
	if what == "":
		return
	var two := LAYERED.has(what)
	_calm = _player(what + ("_calm" if two else ""), -60.0)
	if two:
		_drums = _player(what + "_fight", -60.0)
	_go.call_deferred(_start_serial)

func _go(serial: int) -> void:
	if not is_inside_tree():
		await ready
	# A rapid track switch can free the original players before this deferred callback.
	if serial != _start_serial:
		return
	var a := _calm
	var b := _drums
	if is_instance_valid(a) and a.stream != null:
		a.play()
		_level(a, _duck, FADE_S)
	if b != null and is_instance_valid(b) and b.stream != null:
		b.play()
		if fighting:
			_level(b, 0.0, 0.35)
