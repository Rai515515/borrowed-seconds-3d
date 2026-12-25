extends Node
## A picture of every mission's place for the job board, seen from the start and from each arena (SHOT_OUT = folder).
func _ready() -> void:
	for k in Scenes.S:
		Save.model.mark_talked("scene_" + k)
	Save.persist = false
	for i in range(1, 13):
		var w := (load("res://levels/missions/mission_%02d.tscn" % i) as PackedScene).instantiate()
		add_child(w)
		for f in 20:
			await get_tree().process_frame
		(w.get_node("Hud") as CanvasLayer).visible = false
		var mc := w.get_node("MissionController")
		mc.set_process(false)
		for z in mc._zone_nodes:
			for n in z:
				n.visible = true
		(w.get_node("Player") as Node3D).visible = false
		for n in get_tree().get_nodes_in_group("clockers"):
			(n as Node3D).visible = false
		var spots: Array = []
		for n in w.find_children("*", "Node3D", true, false):
			var nm := String(n.name)
			if nm == "spawn_player" or nm.begins_with("arena_") and not nm.contains("gate") or nm == "mission_end":
				spots.append(n)
		print(i, " ", spots.map(func(s: Node) -> String: return "%s %s" % [s.name, (s as Node3D).global_position]))
		var cam := Camera3D.new()
		cam.fov = 62
		w.add_child(cam)
		var k := 0
		for s in spots:
			var at := (s as Node3D).global_position
			cam.look_at_from_position(at + Vector3(2.6, 3.1, 7.5), at + Vector3(-1.0, 1.9, -7.0))
			cam.current = true
			for f in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.save_jpg("%s/%02d_%d.jpg" % [OS.get_environment("SHOT_OUT"), i, k], 0.92)
			k += 1
			if k > 5:
				break
		w.queue_free()
		await get_tree().process_frame
	get_tree().quit()
