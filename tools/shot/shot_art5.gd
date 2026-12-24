extends Node
## The Pawnbroker with his weapons in the tower, the memories and the "break" ending. Saves to $SHOT_OUT.
var out := OS.get_environment("SHOT_OUT")

func snap(n: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.9)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.persist = false
	for m in [["m2", [0.5, 0.95]], ["m3", [0.5, 0.95]], ["break", [0.08, 0.2, 0.6]]]:
		var p := (load("res://ui/memory/%s.tscn" % ("ending_break" if m[0] == "break" else "memory_" + m[0])) as PackedScene).instantiate() as MemoryPlayer
		add_child(p)
		await get_tree().create_timer(0.3).timeout
		for k in m[1]:
			if m[0] == "break":
				while p.t < 30.0 * k:
					await get_tree().process_frame
			else:
				p.t = p.duration_s * k - 0.05
			await snap("%s_%02d" % [m[0], int(k * 100)])
		get_tree().paused = false
		p.queue_free()
		await get_tree().process_frame
	var w := (load("res://levels/missions/mission_05.tscn") as PackedScene).instantiate()
	add_child(w)
	for i in 20:
		await get_tree().process_frame
	var mc := w.get_node("MissionController") as MissionController
	for z in mc._zone_nodes:
		for n in z:
			n.visible = true
	mc.set_physics_process(false)
	mc.set_process(false)
	var pl := mc.player
	pl.global_position = Vector3(0, 0.1, -56)
	pl.health.max_health = 99999
	pl.health.heal_full()
	mc.set_physics_process(true)
	while not mc.story.boss is Pawnbroker:
		await get_tree().process_frame
	var b := mc.story.boss as Pawnbroker
	await get_tree().create_timer(0.4).timeout
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 60
	for s in [["slam", 0.75, 1.15], ["sweep", 0.8, 1.12], ["coins", 0.6, 0.85], ["freeze", 0.75, 1.2]]:
		b.forced_attack = s[0]
		b.change_state(&"circle")
		b.global_position = Vector3(0, 0.1, -60)
		pl.global_position = Vector3(0, 0.1, -56.5)
		b.face(Vector3(0, 0, 1), 1000.0)
		b.start_attack_named(s[0])
		var t0 := b.clock
		pl.health.heal_full()
		for k in [1, 2]:
			while b.clock - t0 < s[k]:
				await get_tree().process_frame
			cam.look_at_from_position(b.global_position + Vector3(5.0, 3.0, 6.5), b.global_position + Vector3(0, 1.4, 0.8))
			cam.current = true
			get_tree().paused = true
			await snap("boss_%s_%d" % [s[0], k])
			get_tree().paused = false
	cam.look_at_from_position(Vector3(0, 2.4, -50.5), Vector3(0, 4.5, -66))
	cam.current = true
	await snap("tower")
	print("tower draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
