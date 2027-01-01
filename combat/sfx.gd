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

# S9: maintain headroom when impacts, footsteps and telegraphs coincide.
# Voices carry their own metadata; no actor or mission remains referenced here.
const WARNING := ["tele", "tele_heavy", "perfect", "hurt", "blink", "roar"]
const ACCENT := {
	# Body frequency, initial friction, latch delay in ms, resonant plate, length in ms.
	"hit": [223, 0.48, 12, 1183, 83],
	"heavy": [151, 0.81, 27, 488, 146],
	"hit_fist": [181, 0.41, 19, 330, 112],
	"block": [380, 0.29, 7, 1810, 103],
	"shot": [305, 0.30, 31, 1396, 81],
}
const TRIM := {
	"hit": -2.8, "heavy": -3.5, "hit_fist": -2.7, "block": -4.0, "shot": -4.4,
	"kill": -4.0, "slam": -2.0, "boom": -3.0, "roar": -2.0, "orb": -2.0,
}
static var _voices: Array[WeakRef] = []
static var _accents: Dictionary = {}

# Original dry contact followed by a smaller delayed mechanical catch. The
# downward sweep leaves a midrange edge when a phone rolls off the low end.
static func _contact(kind: String) -> AudioStreamWAV:
	if _accents.has(kind):
		return _accents[kind]
	var profile: Array = ACCENT[kind]
	var f := float(profile[0])
	var grit := float(profile[1])
	var latch := float(profile[2]) * 0.001
	var ring := float(profile[3])
	var rate := 16000
	var count := int(profile[4]) * 16
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(f) * 983
	var lp := 0.0
	for i in count:
		var t := float(i) / float(rate)
		var u := maxf(0.0, t - latch)
		var env := 1.0 - float(i) / float(count - 1)
		var phase := TAU * f * (t + 0.008 * (1.0 - exp(-135.0 * t)))
		var noise := rng.randf_range(-1.0, 1.0)
		lp += (noise - lp) * 0.46
		var body := (sin(phase) + 0.34 * sin(phase * 2.17)) * exp(-38.0 * t)
		var scrape := grit * lp * exp(-103.0 * t)
		var latch_click := minf(1.0, u * 3000.0) * exp(-109.0 * u) * (0.53 * sin(TAU * ring * u) + 0.33 * noise)
		var sample := tanh(body + scrape + latch_click) * env * minf(1.0, t * 1800.0)
		pcm.encode_s16(i * 2, roundi(sample * 25500.0))
	var sound := AudioStreamWAV.new()
	sound.mix_rate = rate
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.data = pcm
	_accents[kind] = sound
	return sound

# Reduce existing tails only once. A late swing never silences a warning.
static func _make_room(kind: String) -> void:
	for i in range(_voices.size() - 1, -1, -1):
		var p: Node = _voices[i].get_ref()
		if not is_instance_valid(p) or not p.playing:
			_voices.remove_at(i)
			continue
		var old := String(p.get_meta("s9_kind", ""))
		if old in WARNING or old in TUNED or p.get_meta("s9_trimmed", false):
			continue
		if kind in WARNING or (ACCENT.has(kind) and (ACCENT.has(old) or old.begins_with("swing"))):
			p.volume_db -= 6.5 if kind in WARNING else 4.0
			p.set_meta("s9_trimmed", true)

static func play(parent: Node, kind: String, at: Vector3 = Vector3.INF, db: float = 0.0) -> void:
	if parent == null or not parent.is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	if not TAKES.has(kind):
		push_warning("Sfx: no sound called '%s'" % kind)
		return
	var now := Time.get_ticks_msec()
	var age := now - int(_last.get(kind, -1000))
	var spacing := 78 if kind.begins_with("step_") or kind == "kill" else APART_MS
	if age < spacing:
		return
	if at != Vector3.INF:
		var cam := parent.get_viewport().get_camera_3d()
		if cam != null and cam.global_position.distance_to(at) > FAR:
			return
	_last[kind] = now
	_make_room(kind)
	var pitch := 1.0 if TUNED.has(kind) else randf_range(1.0 - LOOSE, 1.0 + LOOSE)
	var trim := float(TRIM.get(kind, -2.0 if kind.begins_with("step_") else 0.0))
	if age < 220 and kind not in TUNED and kind not in WARNING:
		trim -= 2.5
	var priority := 2 if kind in WARNING or kind in TUNED else (1 if ACCENT.has(kind) else 0)
	_emit(parent, at, kind, _stream(kind), db + trim, pitch, priority)
	if ACCENT.has(kind) and age >= 95:
		_emit(parent, at, kind, _contact(kind), db - (13.0 if kind == "shot" else 10.0), pitch, -1)

static func _emit(parent: Node, at: Vector3, kind: String, sound: AudioStream, level: float, pitch: float, priority: int) -> void:
	if sound == null:
		return
	var p := _free_player(parent, at != Vector3.INF, priority)
	if p == null:
		return
	p.stream = sound
	p.volume_db = level
	p.pitch_scale = pitch
	p.set_meta("s9_priority", priority)
	p.set_meta("s9_kind", kind)
	p.set_meta("s9_trimmed", false)
	for i in range(_voices.size() - 1, -1, -1):
		if _voices[i].get_ref() == p:
			_voices.remove_at(i)
	_voices.append(weakref(p))
	if at != Vector3.INF:
		(p as AudioStreamPlayer3D).global_position = at
	p.play()

static func _free_player(parent: Node, placed: bool, priority: int = 0) -> Node:
	var key := "sfx_pool_3d" if placed else "sfx_pool"
	var pool: Array = parent.get_meta(key, [])
	if pool.is_empty():
		parent.set_meta(key, pool)
	for e in pool:
		if not e.playing:
			return e
	if pool.size() >= POOL_MAX:
		var victim: Node
		var lowest := priority + 1
		for active in pool:
			var rank := int(active.get_meta("s9_priority", 0))
			if rank < lowest:
				lowest = rank
				victim = active
		if victim != null:
			pool.erase(victim)
			pool.append(victim)
		return victim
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

