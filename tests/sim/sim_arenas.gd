extends Node
## C4: a grey-box level with 5 arenas (built here) runs on the mission scene: 9 gates, waves and title from settings,
## crate on the floor (also on a raised slab), no Mission 1 set pieces, boss in the last arena, mission id saved.
## Also checks Mission 1 still counts 3 arenas / 5 gates with its crates at floor height 0.
const MISSION := "res://levels/missions/mission_01.tscn"
const N := 5
const SPACING := 34.0
const SLAB_TOP := 0.5   # arena 4 has a raised slab where the crate goes

var fails := 0
var m: Node
var mc: MissionController
var player: Player

func check(ok: bool, msg: String) -> void:
	if not ok:
		fails += 1
		print("  FAIL ", msg)

func step(n: int = 1) -> void:
	for i in n:
		await get_tree().physics_frame

func wait_until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await step()
	return cond.call()

func zone_z(i: int) -> float:
	return -10.0 - SPACING * i

func _box(parent: Node3D, label: String, size: Vector3, pos: Vector3, solid: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = label
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	parent.add_child(mi)
	mi.position = pos
	if solid:
		var body := StaticBody3D.new()
		body.collision_layer = CombatConsts.L_WORLD
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		body.add_child(cs)
		mi.add_child(body)
	return mi

func _empty(parent: Node3D, label: String, pos: Vector3, scl: Vector3 = Vector3.ONE) -> void:
	var n := Node3D.new()
	n.name = label
	parent.add_child(n)
	n.position = pos
	n.scale = scl

func _grey_level() -> Node3D:
	var lv := Node3D.new()
	lv.name = "Level"
	var length := SPACING * N + 30.0
	_box(lv, "ground", Vector3(30, 1, length), Vector3(0, -0.5, 15.0 - length * 0.5))
	_empty(lv, "spawn_player", Vector3(0, 0, 8))
	_box(lv, "zone_start", Vector3(2, 0.02, 14), Vector3(-14, 0, 8), false)
	for i in N:
		var z := zone_z(i)
		_box(lv, "zone_a%d" % (i + 1), Vector3(2, 0.02, 22), Vector3(-14, 0, z), false)
		if i > 0:
			_box(lv, "zone_alley%d" % i, Vector3(2, 0.02, 12), Vector3(-14, 0, z + SPACING * 0.5), false)
		_empty(lv, "arena_%02d_zone" % (i + 1), Vector3(0, 1.5, z), Vector3(10, 1.5, 10))
		for k in 6:
			_empty(lv, "spawn_a%d_%02d" % [i + 1, k], Vector3(-7.0 + 2.8 * k, 0, z - 8.0))
		# gates sit under the floor when closed height is 0; the controller lifts them to open
		_box(lv, "gate_%02d" % (i * 2 + 1), Vector3(12, 3, 0.4), Vector3(0, 0, z + 12.0))
		if i < N - 1:
			_box(lv, "gate_%02d" % (i * 2 + 2), Vector3(12, 3, 0.4), Vector3(0, 0, z - 12.0))
	_box(lv, "slab", Vector3(3, SLAB_TOP, 3), Vector3(-4, SLAB_TOP * 0.5, zone_z(3) - 3.0))
	_empty(lv, "mission_end", Vector3(0, 0, zone_z(N - 1) - 14.0))
	return lv

func _load(grey: bool) -> void:
	m = (load(MISSION) as PackedScene).instantiate()
	if grey:
		var nav := m.get_node("NavRegion")
		var old := nav.get_node("Level")
		nav.remove_child(old)
		old.free()
		nav.add_child(_grey_level())
		if m.has_node("NightLook"):
			var nl := m.get_node("NightLook")
			m.remove_child(nl)
			nl.free()
		var c := m.get_node("MissionController") as MissionController
		c.mission_id = "test5"
		c.title = "GREY FIVE"
		var w := MissionWaves.new()
		w.hold_arena = 2
		w.hold_s = 4.0
		w.hold_elite_at = 1.0
		for i in N:
			w.arenas.append([] if i == 2 else [PackedStringArray(["clocker", "clocker"])])
		c.waves = w
	add_child(m)
	await step(5)
	mc = m.get_node("MissionController")
	player = m.get_node("Player")

func _crate_y() -> float:
	return (mc.loot._capsule as Node3D).global_position.y

func _ready() -> void:
	await run()
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)

func run() -> void:
	print("Mission 1 unchanged")
	await _load(false)
	check(mc.arena_count == 3 and mc.gates.size() == 5, "3 arenas, 5 gates (got %d, %d)" % [mc.arena_count, mc.gates.size()])
	for a in 3:
		mc.loot._on_arena_started(a)
		check(absf(_crate_y()) < 0.01, "arena %d crate at floor 0 (got %f)" % [a + 1, _crate_y()])
	m.queue_free()
	await step(3)
	print("Grey 5-arena level")
	await _load(true)
	var sp := m.get_node("WaveSpawner") as WaveSpawner
	var hud := m.get_node("Hud") as Hud
	check(mc.arena_count == N and mc.gates.size() == 2 * N - 1, "5 arenas, 9 gates (got %d, %d)" % [mc.arena_count, mc.gates.size()])
	check(mc.story.ito == null, "no Ito outside Mission 1")
	for a in N:
		check(await wait_until(func() -> bool: return mc.is_gate_open(a * 2 + 1), 200), "entry gate of arena %d open" % (a + 1))
		player.global_position = Vector3(0, 0.1, zone_z(a))
		await step(5)
		check(mc.state == &"arena" and mc.current_arena == a, "arena %d started" % (a + 1))
		check(not mc.is_gate_open(a * 2 + 1), "arena %d entry gate shut" % (a + 1))
		var want := SLAB_TOP if a == 3 else 0.0
		check(absf(_crate_y() - want) < 0.01, "arena %d crate at %.1f (got %f)" % [a + 1, want, _crate_y()])
		if a == 2:
			for i in 600:
				await step()
				player.health.heal_full()
				if sp.hold_left < 0.0:
					break
		else:
			check(await wait_until(func() -> bool: return sp.alive.size() == 2, 400), "arena %d wave" % (a + 1))
			await step(40)
			sp.debug_kill_all()
			await step(5)
		check(mc.story.courier == null and mc.story.extras.is_empty(), "no Courier / alley set pieces")
	check(await wait_until(func() -> bool: return mc.story.boss != null, 400), "boss after arena 5")
	check(mc.story.boss.centre.z == zone_z(N - 1), "boss in the last arena")
	await step(90)
	mc.story.boss.debug_kill()
	check(await wait_until(func() -> bool: return mc.state == &"final_clear", 400), "final clear")
	player.global_position = Vector3(0, 0.1, zone_z(N - 1) - 14.0)
	await step(8)
	check(mc.state == &"done" and hud.clear_panel.visible, "clear screen")
	check(Save.model.best_rank.has("test5"), "clear saved under the mission id")
