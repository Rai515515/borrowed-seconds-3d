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
var peak_alive: int = 0
var _token: int = 0   # bumps on restart so stale timers do nothing

func start_arena(a: int, first_wave: int = 0) -> void:
	clear_all()
	arena = a
	wave = first_wave - 1
	running = true
	_token += 1
	_next_wave(_token)

func stop() -> void:
	running = false
	_token += 1

## Death-restart: remove what's left and start the same arena again after `delay`.
func restart_arena(delay: float = 1.0) -> void:
	var a := arena
	clear_all()
	running = false
	_token += 1
	var tok := _token
	await get_tree().create_timer(delay).timeout
	if tok == _token:
		arena = a
		wave = -1
		running = true
		_next_wave(tok)

func clear_all() -> void:
	for c in alive:
		if is_instance_valid(c):
			c.queue_free()
	alive.clear()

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
	wave_started.emit(a, w, count)

## Add one enemy of `type` to the current fight.
func spawn_enemy(type: String, pos: Vector3, tracked: bool = true) -> Clocker:
	var scene: PackedScene = load(MissionWaves.SCENES[type]) if MissionWaves.SCENES.has(type) else enemy_scene
	var c := scene.instantiate() as Clocker
	enemy_root.add_child(c)
	c.global_position = pos + Vector3(0, 0.05, 0)
	c.warp_in(0.5)
	if tracked:
		c.died.connect(_on_died)
		alive.append(c)
	return c

func _on_died(who: Clocker) -> void:
	alive.erase(who)
	if alive.is_empty() and running:
		wave_cleared.emit(arena, wave)
		var tok := _token
		await get_tree().create_timer(wave_gap_s).timeout
		_next_wave(tok)
