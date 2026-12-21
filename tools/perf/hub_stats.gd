extends Node
## H17 hub speed / draw-call measure (windowed, laptop): godot --path . res://tools/perf/hub_stats.tscn
## Fixed views print HUBVIEW draws; then a 3 s warm-up + HUBPERF_T s (default 20) walk around the market
## (all NPCs moving/idle, tower screen live) prints HUBPERF avg FPS, 1 % low, worst frame, max draw calls.
const VIEWS := [
	["arrival", Vector3(0, 2.4, 14.0), Vector3(0, 1.4, 0)],
	["shop", Vector3(0, 2.0, -11.0), Vector3(0, 1.6, -17.6)],
	["board", Vector3(6.5, 2.4, 0.0), Vector3(13.0, 2.6, 0.0)],
	["overtime", Vector3(-6.5, 2.2, 0.0), Vector3(-14.0, 2.0, 0.0)],
	["tower", Vector3(0, 2.6, 7.5), Vector3(0, 3.6, 0)],
	["exit", Vector3(0, 2.4, 10.0), Vector3(0, 1.5, 24.0)],
	["noodle", Vector3(4.0, 2.2, -6.0), Vector3(10.0, 1.6, -12.2)],
	["mara", Vector3(-4.0, 2.2, 5.0), Vector3(-10.5, 1.6, 10.5)],
]
const WAYPOINTS: Array[Vector3] = [Vector3(0, 0, 11), Vector3(0, 0, 5), Vector3(4, 0, 2), Vector3(8, 0, -0.5),
	Vector3(7, 0, -5), Vector3(2, 0, -8), Vector3(-4, 0, -6), Vector3(-8, 0, -3), Vector3(-8, 0, 3),
	Vector3(-4, 0, 6), Vector3(0, 0, 9)]
var hub: Node
var player: Player
var cam: Camera3D
var stage := 0
var vi := 0
var ff := 0
var t := 0.0
var T := 20.0
var wp := 0
var wpt := 0.0
var times: Array[float] = []
var elapsed := 0.0
var max_draws := 0
var max_prims := 0.0

func _ready() -> void:
	Save.reset()
	TimeDebt.reset_run(10.0, 10.0)
	if OS.get_environment("HUBPERF_T") != "":
		T = float(OS.get_environment("HUBPERF_T"))
	hub = (load("res://levels/hub/hub.tscn") as PackedScene).instantiate()
	add_child(hub)
	player = hub.get_node("Player")
	cam = Camera3D.new()
	cam.fov = 65.0
	add_child(cam)
	print("HUBPERF start method=%s adapter=%s window=%s" % [
		str(ProjectSettings.get_setting("rendering/renderer/rendering_method")),
		str(RenderingServer.get_video_adapter_name()), str(get_viewport().get_visible_rect().size)])

func _walk(delta: float) -> void:
	wpt += delta
	if wpt >= 1.4:
		wpt = 0.0
		wp = (wp + 1) % WAYPOINTS.size()
	var target: Vector3 = WAYPOINTS[wp] + Vector3(0, 0.05, 0)
	player.global_position = player.global_position.move_toward(target, 8.0 * delta)
	player.velocity = Vector3.ZERO
	hub.rig.yaw += 0.45 * delta

func _process(delta: float) -> void:
	if stage == 0:
		ff += 1
		if ff == 2:
			cam.current = true
		if ff >= 3:
			var v: Array = VIEWS[vi]
			cam.global_position = v[1]
			cam.look_at(v[2], Vector3.UP)
		if ff == 25:
			print("HUBVIEW %s draws=%d prims=%d" % [VIEWS[vi][0],
				int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
				int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
			vi += 1
			ff = 0
			if vi >= VIEWS.size():
				stage = 1
				ff = 0
				hub.rig.cam.current = true
				hub.rig.yaw = 0.0
				player.global_position = WAYPOINTS[0] + Vector3(0, 0.05, 0)
		return
	if stage == 1:
		_walk(delta)
		t += delta
		if t >= 3.0:
			stage = 2
			t = 0.0
			times.clear()
			elapsed = 0.0
			max_draws = 0
			max_prims = 0.0
		return
	if stage == 2:
		_walk(delta)
		t += delta
		elapsed += delta
		times.append(delta)
		max_draws = maxi(max_draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		max_prims = maxf(max_prims, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		if t >= T:
			_finish()

func _finish() -> void:
	times.sort()
	var n := times.size()
	var sum := 0.0
	for x in times:
		sum += x
	var avg_fps := float(n) / maxf(sum, 0.0001)
	var p99: float = times[clampi(int(n * 0.99), 0, n - 1)]
	var low_fps := 1.0 / maxf(p99, 0.0001)
	print("HUBPERF avg=%.1f fps 1pct_low=%.1f fps worst_ms=%.1f max_draws=%d max_prims=%d frames=%d elapsed=%.1f npcs=%d" % [
		avg_fps, low_fps, times[n - 1] * 1000.0, max_draws, int(max_prims), n, elapsed, hub.crowd.size() + 2])
	get_tree().quit()
