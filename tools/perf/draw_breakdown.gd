extends Node
## Draw-call ablation (needs a window). Spawns FPS_N enemies in arena FPS_ARENA, then switches one group off at a time and prints draws.
##   FPS_N=6 FPS_ARENA=3 godot --path . --rendering-method gl_compatibility --rendering-driver opengl3 res://tools/perf/draw_breakdown.tscn
const MIX: Array[String] = ["clocker", "rusher", "winder", "bailiff", "pinger", "clocker", "rusher", "clocker"]
var m: Node
var mc: MissionController
var player: Player
var t := 0.0
var stage := 0

func _ready() -> void:
	m = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	if m.get_node_or_null("WebQuality") == null:
		var wq := Node.new()
		wq.name = "WebQuality"
		wq.set_script(load("res://levels/missions/web_quality.gd"))
		m.add_child(wq)
	mc = m.get_node("MissionController")
	player = m.get_node("Player")
	player.health.max_health = 1000000.0
	player.health.heal_full()

func draws() -> int:
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func measure(label: String, nodes: Array, prop: String = "visible") -> void:
	var base := 0
	var peak := 0
	for k in 8:
		await frames(1)
		peak = maxi(peak, draws())
	base = peak
	var old: Array = []
	for n in nodes:
		old.append(n.get(prop))
		n.set(prop, false)
	peak = 0
	for k in 8:
		await frames(1)
		peak = maxi(peak, draws())
	for i in nodes.size():
		nodes[i].set(prop, old[i])
	print("DRAWS %-28s with %3d  without %3d  = %3d saved  (%d nodes)" % [label, base, peak, base - peak, nodes.size()])

func _count_surfaces(root: Node) -> int:
	var c := 0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).is_visible_in_tree() and (mi as MeshInstance3D).mesh != null:
			c += (mi as MeshInstance3D).mesh.get_surface_count()
	return c

func _ready_run() -> void:
	var ai := int(OS.get_environment("FPS_ARENA")) - 1 if OS.get_environment("FPS_ARENA") != "" else 2
	var n := int(OS.get_environment("FPS_N")) if OS.get_environment("FPS_N") != "" else 6
	await frames(60)
	mc.state = &"between"
	mc.next_arena = 9
	mc.current_arena = ai
	var z := mc.level.get_node("arena_%02d_zone" % (ai + 1)) as Node3D
	player.global_position = z.global_position + Vector3(0, 0.1, 6)
	for i in n:
		var a := TAU * i / n
		mc.spawner.spawn_enemy(MIX[i % MIX.size()], z.global_position + Vector3(cos(a) * 4.0, 0, sin(a) * 4.0))
	await frames(90)
	print("DRAWS arena=", ai + 1, " enemies=", mc.spawner.alive.size(), " renderer=", RenderingServer.get_current_rendering_method())
	print("SURF level=", _count_surfaces(mc.level), " enemies=", _count_surfaces(m) - _count_surfaces(mc.level))
	var hud := m.get_node("Hud")
	var enemies: Array = get_tree().get_nodes_in_group("clockers")
	var lights := m.find_children("*", "Light3D", true, false)
	var parts: Array = []
	parts.append_array(m.find_children("*", "GPUParticles3D", true, false))
	parts.append_array(m.find_children("*", "CPUParticles3D", true, false))
	var labels := m.find_children("*", "Label3D", true, false)
	var lv_meshes := mc.level.find_children("*", "MeshInstance3D", true, false)
	await measure("HUD", [hud])
	await measure("level meshes", lv_meshes)
	await measure("enemies", enemies)
	await measure("player", [player])
	await measure("lights (%d)" % lights.size(), lights)
	await measure("particles", parts)
	await measure("label3d", labels)
	var env := (m.get_node("WorldEnvironment") as WorldEnvironment).environment
	var g := env.glow_enabled
	env.glow_enabled = false
	await frames(20)
	var pk := 0
	for k in 8:
		await frames(1)
		pk = maxi(pk, draws())
	env.glow_enabled = g
	print("DRAWS %-28s without %3d" % ["glow", pk])
	get_tree().quit()

func _process(_d: float) -> void:
	t += 1.0
	if stage == 0:
		stage = 1
		_ready_run()
