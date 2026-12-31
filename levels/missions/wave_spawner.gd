class_name WaveSpawner
extends Node
## Spawns each arena's waves from the level's `spawn_aN_xx` markers. Next wave when the current one is dead.
## Never more than waves.max_alive enemies alive at once (D-PROVISIONAL-01).
signal wave_started(arena: int, wave: int, count: int)
signal wave_cleared(arena: int, wave: int)
signal arena_finished(arena: int)
@export var waves: MissionWaves
@export var enemy_scene: PackedScene   # fallback for unknown types
@export var wave_gap_s: float = 1.6
@export var min_spawn_distance: float = 6.0
var level: Node3D
var enemy_root: Node3D
var player: Node3D
var alive: Array[Clocker] = []
var arena: int = -1
var wave: int = -1
var running: bool = false
var hold_left: float = -1.0   # "hold the court" arena: seconds still to survive
var _hold_t: float = 0.0
var _elite_in: bool = false
var peak_alive: int = 0
var _token: int = 0   # bumps on restart so stale timers do nothing
var _scene_cache: Dictionary = {} # retain scene resources for this mission, not spawned actors

func start_arena(a: int, first_wave: int = 0) -> void:
	clear_all()
	arena = a
	wave = first_wave - 1
	running = true
	_token += 1
	hold_left = -1.0
	if a == waves.hold_arena:
		_start_hold()
	else:
		_next_wave(_token)

func _start_hold() -> void:
	wave = 0
	hold_left = waves.hold_s
	_hold_t = 1.0
	_elite_in = false
	wave_started.emit(arena, 0, 0)

func _physics_process(delta: float) -> void:
	if hold_left < 0.0 or not running:
		return
	hold_left -= delta
	_hold_t -= delta
	if not _elite_in and hold_left <= waves.hold_s - waves.hold_elite_at:
		_elite_in = true
		_spawn_types([waves.hold_elite])
	if _hold_t <= 0.0 and alive.size() < waves.hold_alive:
		_hold_t = 1.6
		_spawn_types([waves.hold_mix[randi() % waves.hold_mix.size()]])
	if hold_left <= 0.0:
		hold_left = -1.0
		running = false
		warp_out()
		arena_finished.emit(arena)

## Survivors vanish (no kill reward).
func warp_out() -> void:
	for c in alive:
		if is_instance_valid(c):
			HitSpark.spawn(get_tree().current_scene, c.global_position + Vector3(0, 1.0, 0), Color(0.2, 0.95, 1.0), 2.0)
			c.queue_free()
	alive.clear()

func stop() -> void:
	running = false
	_token += 1

## Death-restart (checkpoint per wave): remove what's left and start the same wave again after `delay`.
func restart_wave(delay: float = 1.0) -> void:
	var a := arena
	var w := maxi(wave, 0)
	clear_all()
	running = false
	hold_left = -1.0
	_token += 1
	var tok := _token
	await get_tree().create_timer(delay, false).timeout   # false: a pause holds it
	if tok == _token:
		arena = a
		wave = w - 1
		running = true
		if a == waves.hold_arena:
			_start_hold()
		else:
			_next_wave(tok)

func clear_all() -> void:
	for c in alive:
		if is_instance_valid(c):
			c.queue_free()
	alive.clear()
	get_tree().call_group("orbs", "queue_free")
	get_tree().call_group("floor_marks", "queue_free")

func debug_kill_all() -> void:
	for c in alive.duplicate():
		if is_instance_valid(c):
			c.debug_kill()

func _next_wave(tok: int) -> void:
	if tok != _token or not running:
		return
	wave += 1
	if wave >= waves.wave_count(arena):
		running = false
		arena_finished.emit(arena)
		return
	_spawn(arena, wave)

func markers_for(a: int) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for n in level.find_children("spawn_a%d_*" % (a + 1), "Node3D", true, false):
		out.append(n as Node3D)
	out.sort_custom(func(x: Node3D, y: Node3D) -> bool: return String(x.name) < String(y.name))
	return out

func _spawn(a: int, w: int) -> void:
	var types := waves.types_in(a, w)
	_spawn_types(types)
	wave_started.emit(a, w, types.size())

func _spawn_types(types: Variant) -> void:
	var a := arena
	var count := mini(types.size(), waves.max_alive - alive.size())
	var ms := markers_for(a)
	var ppos := player.global_position if player != null else Vector3.ZERO
	var far: Array[Node3D] = []
	var near: Array[Node3D] = []
	for m in ms:
		var d := Vector2(m.global_position.x - ppos.x, m.global_position.z - ppos.z).length()
		(far if d > min_spawn_distance else near).append(m)
	far.shuffle()
	near.shuffle()
	var order := far + near
	for i in count:
		var m := order[i % order.size()]
		var pos := m.global_position
		if i >= order.size():
			var ang := float(i) * 2.4
			pos += Vector3(cos(ang), 0, sin(ang)) * 1.6
		spawn_enemy(types[i], pos)
	peak_alive = maxi(peak_alive, alive.size())

## The actual mission's roster only; do not instantiate dummy enemies or fire
## their ready/signals to warm resources. Holds and ambushes need the same cache.
func roster_scene_ids() -> Array[String]:
	var ids: Dictionary = {}
	if waves == null:
		return []
	for set_waves in waves.arenas:
		for group in set_waves:
			for kind in group:
				ids[String(kind).trim_suffix("+")] = true
	if waves.hold_arena >= 0 and waves.hold_arena < waves.arenas.size():
		for kind in waves.hold_mix:
			ids[String(kind).trim_suffix("+")] = true
		ids[waves.hold_elite.trim_suffix("+")] = true
	for ambush in waves.ambushes:
		if ambush.size() >= 2:
			for entry in ambush[1]:
				if not entry.is_empty():
					ids[String(entry[0]).trim_suffix("+")] = true
	var result: Array[String] = []
	for kind in ids:
		if MissionWaves.SCENES.has(kind):
			result.append(kind)
	result.sort()
	return result

func prime_enemy_scenes() -> int:
	for kind in roster_scene_ids():
		_scene_for(kind)
	return _scene_cache.size()

func _scene_for(kind: String) -> PackedScene:
	kind = kind.trim_suffix("+")
	if not MissionWaves.SCENES.has(kind):
		return enemy_scene
	if not _scene_cache.has(kind):
		var scene := load(MissionWaves.SCENES[kind]) as PackedScene
		if scene == null:
			return enemy_scene
		_scene_cache[kind] = scene
	return _scene_cache[kind] as PackedScene

## Add one enemy of `type` to the current fight.
func spawn_enemy(type: String, pos: Vector3, tracked: bool = true) -> Clocker:
	var top := type.ends_with("+")
	type = type.trim_suffix("+")
	var scene: PackedScene = _scene_for(type)
	var c := scene.instantiate() as Clocker
	enemy_root.add_child(c)
	c.global_position = pos + Vector3(0, 0.05, 0)
	c.warp_in(0.5)
	if waves != null:
		c.dmg_mult = waves.dmg_mult
	if waves != null and waves.hp_mult != 1.0:
		c.health.max_health *= waves.hp_mult
		c.health.heal_full()
	if top:
		c.make_elite()
		c.dmg_mult *= 1.2
	if tracked:
		c.died.connect(_on_died)
		alive.append(c)
	return c

func _on_died(who: Clocker) -> void:
	alive.erase(who)
	if alive.is_empty() and running and hold_left < 0.0:
		wave_cleared.emit(arena, wave)
		var tok := _token
		await get_tree().create_timer(wave_gap_s, false).timeout
		_next_wave(tok)
