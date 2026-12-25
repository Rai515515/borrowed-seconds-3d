extends Node
## Pictures of a conversation as the player sees it. SCENE=level path, CLEARED="1,2", TALKED="flag,flag", DO="" | boss | reveal | won | after,
## MID=mission scenes only, EVERY=n (a picture every n lines), NAME, SHOT_OUT. READ=n: play the first n lines at reading speed (for --write-movie).
func _ready() -> void:
	Save.reset()
	Save.persist = false
	for id in OS.get_environment("CLEARED").split(",", false):
		Save.model.record_clear(id, "B", 200.0)
	for f in OS.get_environment("TALKED").split(",", false):
		Save.model.mark_talked(f)
	Save.model.ending = OS.get_environment("SHOT_ENDING")
	var w := (load(OS.get_environment("SCENE")) as PackedScene).instantiate()
	add_child(w)
	get_tree().current_scene = self
	for i in 20:
		await get_tree().process_frame
	var mc := w.get_node_or_null("MissionController") as MissionController
	var what := OS.get_environment("DO")
	if mc != null and what != "":
		for z in mc._zone_nodes:
			for n in z:
				n.visible = true
		var zone := mc.level.get_node("arena_%02d_zone" % mc.arena_count) as Node3D
		mc.player.global_position = Vector3(zone.global_position.x, mc.floor_y(zone.global_position) + 0.1, zone.global_position.z + 4)
		if what in ["reveal", "won"]:
			for k in Scenes.S:
				if String(k).ends_with("_boss") or (what == "won" and k == "m5_reveal"):
					Save.model.mark_talked("scene_" + k)
		if what == "after":
			mc.story.talk(OS.get_environment("MID"))
		else:
			mc.story.start_boss()
			await get_tree().create_timer(1.2).timeout
			if what == "reveal":
				mc.story.boss._enter_phase(2)
			elif what == "won":
				mc.story.boss.health.damage(99999.0)
				mc.story.boss._die(HitInfo.new())
				mc.story.boss.defeated.emit()
				await get_tree().create_timer(1.6).timeout
	var t: TalkScene = null
	for i in 400:
		t = get_tree().get_first_node_in_group("talk_scene") as TalkScene
		if t != null:
			break
		for m in get_tree().root.find_children("*", "MemoryPlayer", true, false):
			(m as MemoryPlayer)._end(true)
		await get_tree().process_frame
	if t == null:
		print("NO TALK SCENE")
	var every := maxi(int(OS.get_environment("EVERY")), 1)
	var n := 0
	while is_instance_valid(t) and not t.done:
		for i in 5:
			await get_tree().process_frame
		if not is_instance_valid(t) or t.done:
			break
		if t._hold > 0.0:
			if OS.get_environment("HOLDS") == "1":
				get_viewport().get_texture().get_image().save_jpg("%s/%s_%02dh.jpg" % [OS.get_environment("SHOT_OUT"), OS.get_environment("NAME"), n], 0.85)
			continue
		if OS.get_environment("READ") != "":
			if n >= int(OS.get_environment("READ")):
				break
			await get_tree().create_timer(1.3 + t._text.text.length() * 0.05, true).timeout
			n += 1
			if is_instance_valid(t):
				t._typed = 999.0
				t.advance()
			continue
		t._typed = 999.0
		await get_tree().process_frame
		await get_tree().process_frame
		if n % every == 0:
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [OS.get_environment("SHOT_OUT"), OS.get_environment("NAME"), n], 0.85)
		n += 1
		if is_instance_valid(t):
			t.advance()
	print(OS.get_environment("NAME"), " lines ", n, " paused after: ", get_tree().paused)
	get_tree().quit()
