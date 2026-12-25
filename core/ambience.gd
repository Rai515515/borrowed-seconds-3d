class_name Ambience
extends Node
## What a place sounds like under the music (assets/audio/ambience, made by tools/music/make_sounds.py), and what its floor is made of.
## Works like Music: no autoload, one node on the root, made when first used. It plays on the Sound bus, so the SOUND slider is its volume.
const DIR := "res://assets/audio/ambience/amb_%s.ogg"
const FADE_S := 1.0
## place -> [bed, ground]
const PLACES := {
	"title": ["market", "wet"], "market": ["market", "wet"], "tide": ["tide", "wood"], "row": ["row", "stone"], "after": ["morning", "stone"],
	"1": ["market", "wet"], "2": ["roofs", "wet"], "3": ["depot", "wet"], "4": ["roofs", "wet"],
	"6": ["tide", "wood"], "7": ["ferry", "wood"], "8": ["bank", "stone"], "9": ["archive", "wood"], "10": ["works", "metal"],
	"11": ["tower", "stone"], "12": ["tower", "stone"], "5": ["tower", "stone"], "job": ["depot", "wet"], "overtime": ["depot", "wet"],
}
static var me: Ambience
var bed: String = ""
var _p: AudioStreamPlayer
var _before: String = "-"

static func _node() -> Ambience:
	if me == null or not is_instance_valid(me):
		me = Ambience.new()
		me.name = "Ambience"
		me.process_mode = Node.PROCESS_MODE_ALWAYS
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(me)
	return me

static func enter(place: String) -> void:
	var p: Array = PLACES.get(place, PLACES["job"])
	Sfx.ground = p[1]
	_node()._start(p[0])

## A film has its own place ("" = silence), then back.
static func scene(what: String) -> void:
	var m := _node()
	if m._before == "-":
		m._before = m.bed
	m._start(what)

static func scene_over() -> void:
	var m := _node()
	if m._before != "-":
		var b := m._before
		m._before = "-"
		m._start(b)

## A sound of a conversation or a film: goes on when the scene that asked for it is over, and while the game is paused.
static func sound(kind: String, db: float = 0.0) -> void:
	var m := _node()
	if m.is_inside_tree():
		Sfx.play(m, kind, Vector3.INF, db)

func _start(what: String) -> void:
	if what == bed:
		return
	bed = what
	if _p != null and is_instance_valid(_p):
		var old := _p
		var t := old.create_tween()
		t.tween_property(old, "volume_db", -60.0, FADE_S)
		t.tween_callback(old.queue_free)
	_p = null
	if what == "" or DisplayServer.get_name() == "headless" or not ResourceLoader.exists(DIR % what):
		return
	_p = AudioStreamPlayer.new()
	var s := load(DIR % what) as AudioStreamOggVorbis
	s.loop = true
	_p.stream = s
	Music.bus("Sound")
	_p.bus = &"Sound"
	_p.volume_db = -40.0
	add_child(_p)
	_go.call_deferred(_p)

func _go(p: AudioStreamPlayer) -> void:
	if not is_inside_tree():
		await ready
	if is_instance_valid(p):
		p.play()
		p.create_tween().tween_property(p, "volume_db", 0.0, FADE_S)
