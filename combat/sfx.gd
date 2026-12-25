class_name Sfx
extends RefCounted
## Short sounds: assets/audio/sfx/<kind>_1.wav, _2, ... made by tools/music/make_sounds.py, which also holds how loud each one is.
## play(parent, kind) = from everywhere; play(parent, kind, at) = from that place in the world: quieter with distance, left or right of you.
## Every time another take and a slightly different pitch, so nothing sounds like a machine gun.
const DIR := "res://assets/audio/sfx/%s_%d.wav"
const TAKES := {
	"step_wet": 6, "step_stone": 6, "step_wood": 6, "step_metal": 6, "step_water": 5, "step_mech": 5, "step_big": 4,
	"swing": 5, "swing_heavy": 3, "swing_fist": 3, "hit": 5, "heavy": 4, "hit_fist": 4, "hurt": 3, "block": 3, "kill": 4,
	"dodge": 3, "jump": 3, "land": 3, "shot": 4, "reload": 2, "lock": 1, "tele": 3, "tele_heavy": 2, "orb": 2, "roar": 2,
	"slam": 3, "boom": 3, "break": 3, "gate_up": 2, "gate_down": 2, "pickup": 4, "heal": 1, "buy": 2, "nope": 1, "stamp": 2,
	"tick": 3, "up": 1, "down": 1, "win": 1, "fall": 1, "perfect": 1, "blink": 2, "wipe": 1, "rush": 2, "bell": 1,
	"radio": 3, "radio_lost": 1, "line_dead": 1, "bowl": 2, "give": 1, "mask_off": 1, "vault": 1, "key_glow": 1, "tear": 1,
	"power_down": 1, "crowd_up": 1, "kite": 1,
}
const LOOSE := 0.06                    # pitch: up to 6 % higher or lower
const TUNED: Array[String] = ["up", "down", "win", "heal", "bell", "give", "key_glow", "perfect", "buy", "mask_off", "power_down", "vault", "crowd_up"]
const APART_MS := 45                   # the same sound twice within this time = one sound
const POOL_MAX := 14                   # per parent, so a phone never plays more than it can
const NEAR := 7.0                      # full loudness up to here (the camera is about 4.5 m behind him)
const FAR := 34.0
static var ground: String = "wet"      # what the street is made of here (Ambience.enter sets it)
static var _cache: Dictionary = {}
static var _last: Dictionary = {}
static var _take: Dictionary = {}

static func play(parent: Node, kind: String, at: Vector3 = Vector3.INF, db: float = 0.0) -> void:
	if parent == null or not parent.is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	if not TAKES.has(kind):
		push_warning("Sfx: no sound called '%s'" % kind)
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(kind, -1000)) < APART_MS:
		return
	if at != Vector3.INF:
		var cam := parent.get_viewport().get_camera_3d()
		if cam != null and cam.global_position.distance_to(at) > FAR:
			return
	_last[kind] = now
	var p := _free_player(parent, at != Vector3.INF)
	p.stream = _stream(kind)
	p.volume_db = db
	p.pitch_scale = 1.0 if TUNED.has(kind) else randf_range(1.0 - LOOSE, 1.0 + LOOSE)
	if at != Vector3.INF:
		(p as AudioStreamPlayer3D).global_position = at
	p.play()

static func _free_player(parent: Node, placed: bool) -> Node:
	var key := "sfx_pool_3d" if placed else "sfx_pool"
	var pool: Array = parent.get_meta(key, [])
	if pool.is_empty():
		parent.set_meta(key, pool)
	for e in pool:
		if not e.playing:
			return e
	if pool.size() >= POOL_MAX:
		var old: Node = pool.pop_front()       # the oldest one makes room
		pool.append(old)
		return old
	var p: Node
	if placed:
		var q := AudioStreamPlayer3D.new()
		q.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		q.unit_size = NEAR
		q.max_db = 0.0
		q.max_distance = FAR
		q.panning_strength = 0.7
		q.attenuation_filter_cutoff_hz = 9000.0
		p = q
	else:
		p = AudioStreamPlayer.new()
	Music.bus("Sound")
	p.set("bus", &"Sound")
	parent.add_child(p)
	pool.append(p)
	return p

## Never the same take twice in a row.
static func _stream(kind: String) -> AudioStream:
	var n: int = TAKES[kind]
	var k := 1
	if n > 1:
		k = 1 + (int(_take.get(kind, 0)) + randi_range(0, n - 2)) % n
	_take[kind] = k
	var id := "%s_%d" % [kind, k]
	if not _cache.has(id):
		_cache[id] = load(DIR % [kind, k])
	return _cache[id]
