extends Node
## Laptop FPS sanity (NOT a phone number): godot --path . res://tools/fps_arena3.tscn
## 20 s with a mixed group (FPS_N, default 8) in arena FPS_ARENA (1..3, default 3) after a 3 s warm-up. Needs a window.
const MIX: Array[String] = ["clocker", "rusher", "winder", "bailiff", "pinger", "clocker", "rusher", "clocker"]
var m: Node
var mc: MissionController
var player: Player
var t := 0.0
var frames := 0
var worst := 0.0
var started := false
var begun := false
var times: Array[float] = []
var draws := 0.0
var prims := 0.0

func _ready() -> void:
	m = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	mc = m.get_node("MissionController")
	player = m.get_node("Player")
	player.health.max_health = 1000000.0
	player.health.heal_full()

func _process(delta: float) -> void:
	t += delta
	if not begun and t > 1.0:
		begun = true
		var ai := int(OS.get_environment("FPS_ARENA")) - 1 if OS.get_environment("FPS_ARENA") != "" else 2
		var n := int(OS.get_environment("FPS_N")) if OS.get_environment("FPS_N") != "" else 8
		mc.state = &"between"
		mc.next_arena = 9
		mc.current_arena = ai
		var z := mc.level.get_node("arena_%02d_zone" % (ai + 1)) as Node3D
		player.global_position = z.global_position + Vector3(0, 0.1, 6)
		for i in n:
			var a := TAU * i / n
			mc.spawner.spawn_enemy(MIX[i % MIX.size()], z.global_position + Vector3(cos(a) * 4.0, 0, sin(a) * 4.0))
		t = 0.0
		return
	if not begun:
		return
	if t > 3.0 and not started:
		started = true
		frames = 0
		t = 0.0
		worst = 0.0
		print("alive enemies: ", mc.spawner.alive.size())
		return
	if started:
		frames += 1
		worst = maxf(worst, delta)
		times.append(delta)
		draws = maxf(draws, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		prims = maxf(prims, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		if t >= 20.0:
			var avg := float(frames) / t
			var msg := "ARENA%s n=%d, 20 s: avg %.1f FPS, worst frame %.1f ms, renderer=%s" % [OS.get_environment("FPS_ARENA") if OS.get_environment("FPS_ARENA") != "" else "3", mc.spawner.alive.size(), avg, worst * 1000.0, ProjectSettings.get_setting("rendering/renderer/rendering_method")]
			times.sort()
			var slow := times.slice(int(times.size() * 0.99))
			var sum := 0.0
			for d in slow:
				sum += d
			msg += ", 1%% low %.1f FPS, max draws %d, max prims %d" % [slow.size() / sum, draws, prims]
			print(msg)
			DirAccess.make_dir_recursive_absolute("res://build")
			var f := FileAccess.open("res://build/fps_arena3.txt", FileAccess.WRITE)
			f.store_line(msg)
			get_tree().quit()
