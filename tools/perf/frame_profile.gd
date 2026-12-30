extends Node
## Frame-time percentiles and cost ablation in one arena (needs a window). Software-renderer numbers are only comparable
## with each other, never with a phone.  godot --path . --resolution 960x540 res://tools/perf/frame_profile.tscn [-- --touch]
const MIX: Array[String] = ["clocker", "rusher", "winder", "bailiff", "pinger", "clocker"]
const N := 120
var m: Node
var mc: MissionController
var player: Player

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	m = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	print("LOAD mission_01 %d ms (cold, includes resources)" % (Time.get_ticks_msec() - t0))
	mc = m.get_node("MissionController")
	player = m.get_node("Player")
	player.health.max_health = 1000000.0
	player.health.heal_full()
	_run()

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func sample(label: String) -> void:
	await frames(10)
	var ft: Array[float] = []
	var proc := 0.0
	var phys := 0.0
	var draws := 0.0
	var prims := 0.0
	var last := Time.get_ticks_usec()
	for i in N:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		ft.append((now - last) / 1000.0)
		last = now
		proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		draws = maxf(draws, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		prims = maxf(prims, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	ft.sort()
	print("PROF %-22s median %6.1f p95 %6.1f p99 %6.1f ms | process %5.1f physics %5.2f ms | draws %4d prims %7d" % [label, ft[N / 2], ft[int(N * 0.95)], ft[int(N * 0.99)], proc / N, phys / N, draws, prims])

func without(label: String, nodes: Array, prop: String, off: Variant) -> void:
	var old: Array = []
	for n in nodes:
		old.append(n.get(prop) if is_instance_valid(n) else null)
		if is_instance_valid(n):
			n.set(prop, off)
	await sample(label)
	for i in nodes.size():
		if is_instance_valid(nodes[i]):
			nodes[i].set(prop, old[i])

func _run() -> void:
	await frames(30)
	mc.state = &"between"
	mc.next_arena = 9
	mc.current_arena = 2
	var z := mc.level.get_node("arena_03_zone") as Node3D
	player.global_position = z.global_position + Vector3(0, 0.1, 6)
	for i in MIX.size():
		var a := TAU * i / MIX.size()
		mc.spawner.spawn_enemy(MIX[i], z.global_position + Vector3(cos(a) * 4.0, 0, sin(a) * 4.0))
	await frames(60)
	print("PROF renderer=", RenderingServer.get_current_rendering_method(), " size=", get_viewport().get_visible_rect().size)
	await sample("baseline")
	if OS.get_environment("PROF_BASE_ONLY") != "":
		get_tree().quit()
		return
	var lights := m.find_children("*", "Light3D", true, false)
	var shadowed := lights.filter(func(l: Light3D) -> bool: return l.shadow_enabled)
	print("PROF lights=", lights.size(), " with_shadow=", shadowed.size())
	await without("no_dynamic_shadows", shadowed, "shadow_enabled", false)
	var parts: Array = m.find_children("*", "GPUParticles3D", true, false) + m.find_children("*", "CPUParticles3D", true, false)
	await without("no_particles(%d)" % parts.size(), parts, "visible", false)
	var env := (m.get_node("WorldEnvironment") as WorldEnvironment).environment
	var glow := env.glow_enabled
	var fog := env.fog_enabled
	env.glow_enabled = false
	env.fog_enabled = false
	await sample("no_glow_fog(%s,%s)" % [glow, fog])
	env.glow_enabled = glow
	env.fog_enabled = fog
	var see_through: Array = []
	var mats := {}
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i)
			if mat == null:
				continue
			mats[mat] = true
			if (mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED) and mi not in see_through:
				see_through.append(mi)
	print("PROF visible_materials=", mats.size(), " transparent_meshes=", see_through.size())
	await without("no_transparent", see_through, "visible", false)
	await without("no_level_meshes", mc.level.find_children("*", "MeshInstance3D", true, false), "visible", false)
	await without("no_enemies", get_tree().get_nodes_in_group("clockers"), "visible", false)
	await without("no_player", [player], "visible", false)
	await without("no_hud", [m.get_node("Hud")], "visible", false)
	get_viewport().disable_3d = true
	await sample("ui_only(3d off)")
	get_viewport().disable_3d = false
	print("PROF memory static %.0f MB | texture %.0f MB | buffer %.0f MB | video %.0f MB | nodes %d objects %d" % [
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT)])
	get_tree().quit()
