extends Node
## The enemies and bosses in a real mission, in the game's own light: LEVEL, FOES="deckhand,harpooner", BOSS=scene name, OUT, WAIT s.
func _ready() -> void:
	Save.persist = false
	for id in Campaign.ORDER:
		Save.model.record_clear(id, "B", 200.0)
	for k in Scenes.S:
		Save.model.mark_talked("scene_" + k)
	var w := (load("res://levels/missions/mission_%s.tscn" % OS.get_environment("LEVEL")) as PackedScene).instantiate()
	add_child(w)
	get_tree().current_scene = self
	var mc := w.get_node("MissionController") as MissionController
	mc.player.input.simulated = true
	for i in 10:
		await get_tree().process_frame
	mc.next_arena = 99
	mc.hud._lines.clear()
	mc.hud.hide_banner_now()
	for z in mc._zone_nodes:
		for n in z:
			n.visible = true
	var zone := mc.zones[mini(1, mc.zones.size() - 1)]
	var c := zone.global_position
	c.y = mc.floor_y(c)
	mc.player.global_position = c + Vector3(0, 0.1, 6)
	mc.rig.yaw = 0.0
	mc.player.snap_face(Vector3(0, 0, -1))
	var foes := OS.get_environment("FOES").split(",", false)
	for i in foes.size():
		mc.spawner.spawn_enemy(foes[i].trim_suffix("+"), c + Vector3((i - (foes.size() - 1) * 0.5) * 2.6, 0, -1.5 - (i % 2) * 1.2), foes[i].ends_with("+"))
	if OS.get_environment("BOSS") != "":
		var b := (load("res://enemies/%s.tscn" % OS.get_environment("BOSS")) as PackedScene).instantiate() as Collector
		mc.spawner.enemy_root.add_child(b)
		b.centre = c
		b.global_position = c + Vector3(0, 0.05, -1.5)
		b.warp_in(0.2)
	await get_tree().create_timer(float(OS.get_environment("WAIT"))).timeout
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT"), 0.88)
	print("draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
