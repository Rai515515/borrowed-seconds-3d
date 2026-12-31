extends "res://tools/perf/art_audit.gd"
## One place per process: load time, memory, draw calls and frame-time percentiles (software GPU unless run on real hardware).
## PLACE=hub|m01..m12|low_tide|winders_row|overtime|b01|b04|b05|b12 (boss fights). OUT=dir for a picture. FRAMES=n.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(1)
	Save.persist = false
	Save.reset()
	TalkScene.fast = true
	var place := OS.get_environment("PLACE")
	var boss := place.begins_with("b")
	await frames(5)
	await _open("m" + place.substr(1) if boss else place)
	var mc := root.get_node_or_null("MissionController") as MissionController
	if boss:
		var z := mc.level.get_node("arena_%02d_zone" % mc.arena_count) as Node3D
		mc.state = &"arena"
		mc.current_arena = mc.arena_count - 1
		mc.next_arena = 99
		(root.get_node("Player") as Node3D).global_position = z.global_position + Vector3(0, 0.1, 4)
		mc.story.start_boss()
	elif mc != null and place != "overtime":
		_arena(0, MIX, 4.0)
	# No GPU here: skip drawing while the place settles (needs --fixed-fps; memory and draw counts are read with drawing on).
	RenderingServer.render_loop_enabled = false
	await frames(90)
	get_viewport().disable_3d = false
	RenderingServer.render_loop_enabled = true
	await frames(8)
	var n := int(OS.get_environment("FRAMES")) if OS.get_environment("FRAMES") != "" else 240
	var ms: Array[float] = []
	var draws := 0
	var peak := 0.0
	var last := Time.get_ticks_usec()
	for i in n:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		ms.append((now - last) / 1000.0)
		last = now
		draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		peak = maxf(peak, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0)
	ms.sort()
	print("PROF\t%s\tp50 %.1f\tp95 %.1f\tp99 %.1f\tdraws %d\ttex_peak %.1f" % [place, ms[n / 2], ms[int(n * 0.95)], ms[int(n * 0.99)], draws, peak])
	_mem(place)
	if out != "" or OS.get_environment("OUT") != "":
		out = OS.get_environment("OUT")
		DirAccess.make_dir_recursive_absolute(out)
		await _shot(place)
	get_tree().paused = false
	get_tree().quit()
