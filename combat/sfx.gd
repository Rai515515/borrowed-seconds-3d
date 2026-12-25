class_name Sfx
extends RefCounted
## Short sounds. assets/audio/sfx/<kind>.wav (made by tools/music/make_music.py); without a file the old beep is synthesised.
## kind: [start Hz, end Hz, seconds, volume dB, noise 0..1]
const KINDS := {
	"tele": [300.0, 700.0, 0.35, -16.0, 0.0], "tele_heavy": [110.0, 260.0, 0.6, -12.0, 0.15],
	"orb": [900.0, 1500.0, 0.5, -18.0, 0.0], "block": [1400.0, 900.0, 0.09, -12.0, 0.6],
	"break": [500.0, 90.0, 0.35, -9.0, 0.7], "roar": [160.0, 60.0, 1.1, -8.0, 0.4],
	"pickup": [700.0, 1400.0, 0.14, -15.0, 0.0], "blink": [1200.0, 200.0, 0.25, -14.0, 0.3],
	"stamp": [170.0, 45.0, 0.20, -7.0, 0.45], "tick": [2300.0, 1500.0, 0.025, -21.0, 0.35], "up": [520.0, 1560.0, 0.16, -17.0, 0.05],
	"down": [420.0, 130.0, 0.22, -15.0, 0.15],
	"swing": [900.0, 500.0, 0.1, -20.0, 0.9], "hit": [200.0, 80.0, 0.1, -13.0, 0.5], "heavy": [160.0, 50.0, 0.2, -10.0, 0.6],
	"hurt": [260.0, 70.0, 0.2, -11.0, 0.4], "dodge": [1200.0, 400.0, 0.2, -20.0, 0.9], "perfect": [1200.0, 1800.0, 0.4, -13.0, 0.0],
	"fall": [420.0, 40.0, 1.0, -10.0, 0.2], "win": [600.0, 1200.0, 0.8, -13.0, 0.0],
}
const POOL_MAX := 8
static var _cache: Dictionary = {}

static func play(parent: Node, kind: String) -> void:
	if parent == null or not parent.is_inside_tree() or not KINDS.has(kind):
		return
	var pool: Array = parent.get_meta("sfx_pool", [])
	if pool.is_empty():
		parent.set_meta("sfx_pool", pool)
	var p: AudioStreamPlayer = null
	for e in pool:
		if not e.playing:
			p = e
			break
	if p == null and pool.size() < POOL_MAX:
		p = AudioStreamPlayer.new()
		Music.bus("Sound")
		p.bus = &"Sound"
		parent.add_child(p)
		pool.append(p)
	if p == null:
		p = pool[0] as AudioStreamPlayer
	p.stream = _stream(kind)
	p.volume_db = KINDS[kind][3]
	p.play()

static func _stream(kind: String) -> AudioStreamWAV:
	if _cache.has(kind):
		return _cache[kind]
	var file := "res://assets/audio/sfx/%s.wav" % kind
	if DisplayServer.get_name() != "headless" and ResourceLoader.exists(file):
		_cache[kind] = load(file)
		return _cache[kind]
	var k: Array = KINDS[kind]
	var rate := 22050
	var n := int(rate * float(k[2]))
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	for i in n:
		var x := float(i) / n
		phase += TAU * lerpf(k[0], k[1], x) / rate
		var v := lerpf(sin(phase), rng.randf_range(-1.0, 1.0), k[4])
		v *= minf(x * 20.0, 1.0) * (1.0 - x)
		data.encode_s16(i * 2, int(v * 20000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	_cache[kind] = w
	return w
