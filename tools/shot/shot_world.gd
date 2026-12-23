extends Node
## Still pictures of any scene from given spots. SHOT_LIST = "scene|x,y,z|lookx,looky,lookz|name;..."; SHOT_CLEARED = missions
## already cleared ("1,2,3"); SHOT_OUT = folder.
func _ready() -> void:
	for id in OS.get_environment("SHOT_CLEARED").split(",", false):
		Save.model.record_clear(id, "B", 200.0)
		Save.model.mark_talked("overtime_seen")
	Save.model.ending = OS.get_environment("SHOT_ENDING")
	for f in ["opening", "hub_first_visit", "hub_after_first", "overtime_seen", "arrived_tide", "arrived_row"]:
		Save.model.mark_talked(f)
	Save.persist = false
	var last := ""
	var world: Node = null
	for job in OS.get_environment("SHOT_LIST").split(";", false):
		var p := job.split("|")
		if p[0] != last:
			if world != null:
				world.queue_free()
				await get_tree().process_frame
			world = (load(p[0]) as PackedScene).instantiate()
			add_child(world)
			last = p[0]
			for i in 25:
				await get_tree().process_frame
			var mc := world.get_node_or_null("MissionController")
			if mc != null:
				mc.set_process(false)
				for z in mc._zone_nodes:
					for n in z:
						n.visible = true
		var cam := Camera3D.new()
		add_child(cam)
		cam.fov = 65
		var a := p[1].split_floats(",")
		var b := p[2].split_floats(",")
		cam.look_at_from_position(Vector3(a[0], a[1], a[2]), Vector3(b[0], b[1], b[2]))
		cam.current = true
		for i in 4:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.resize(960, 540)
		img.save_jpg("%s/%s.jpg" % [OS.get_environment("SHOT_OUT"), p[3]], 0.85)
		print(p[3], " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		cam.queue_free()
	get_tree().quit()
