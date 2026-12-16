extends Node
## Dev tool: windowed screenshots. `godot --path . res://tools/shot/shot_d2.tscn -- <scenario>...`
## Writes docs/screens/draft2/<name>.png
var m: Node
var mc: MissionController
var player: Player

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func snap(name_: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://docs/screens/draft2/%s.png" % name_)
	print("shot ", name_)

func load_mission() -> void:
	if m != null:
		m.queue_free()
		await frames(3)
	m = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	mc = m.get_node("MissionController")
	player = m.get_node("Player")
	player.input.simulated = true
	player.health.max_health = 100000.0
	player.health.heal_full()
	await frames(20)

func zone_pos(i: int) -> Vector3:
	var p := (mc.level.get_node("arena_%02d_zone" % (i + 1)) as Node3D).global_position
	return Vector3(p.x, 0.1, p.z)

## Put the player in arena i and start it.
func enter_arena(i: int, wait: int = 150) -> void:
	mc.next_arena = i
	player.global_position = zone_pos(i) + Vector3(0, 0, 3)
	await frames(wait)

func nearest() -> Node3D:
	var best: Node3D
	for n in get_tree().get_nodes_in_group("targetable"):
		var t := n as Node3D
		if best == null or t.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position):
			best = t
	return best

func _ready() -> void:
	for s in OS.get_cmdline_user_args():
		await call("sc_" + s)
	get_tree().quit()

func sc_free_run() -> void:
	await load_mission()
	player.input.sim_move = Vector2(0, -1)
	await frames(75)
	await snap("cam_free_run")

func sc_lock_wall() -> void:
	await load_mission()
	await enter_arena(0)
	var t := nearest()
	player.global_position = Vector3(-6.5, 0.1, zone_pos(0).z)
	t.global_position = player.global_position + Vector3(2.5, 0, 0)
	player.set_lock(t)
	await frames(60)
	await snap("cam_lock_wall")

func sc_juggle() -> void:
	await load_mission()
	await enter_arena(0)
	var t := nearest()
	player.global_position = t.global_position + Vector3(0, 0.05, 1.8)
	player.set_lock(t)
	await frames(30)
	player.input.sim_move = Vector2(0, 1)
	player.input.press(&"attack")
	await frames(3)
	player.input.sim_move = Vector2.ZERO
	await frames(24)
	player.input.release(&"attack")
	await frames(8)
	player.input.tap(&"attack")
	await frames(8)
	await snap("cam_juggle")

func sc_anims() -> void:
	await load_mission()
	mc.next_arena = 3   # no waves: empty street
	var rig := m.get_node("CameraRig") as CameraRig
	rig.base_distance = 3.2
	for id in Player.MOVE_IDS:
		var mv: MoveData = player.moves[id]
		player.global_position = Vector3(0, 0.05, 9)
		player.velocity = Vector3.ZERO
		player.change_state(&"idle")
		player.snap_face(Vector3(-0.8, 0, -0.6))
		if String(id).begins_with("air_") or id == &"helm_breaker":
			player.global_position.y = 1.6
			await frames(1)
		await frames(20)
		player.start_attack(mv)
		await frames(maxi(int((mv.startup_s + 0.03) * 60.0), 1))
		await snap("anim_%s" % id)
		await frames(40)

const VIEWS := [["street", Vector3(0, 3.0, 4.5), Vector3(0, 1.0, -6), Vector3(0, 0.1, 9)],
	["arena1", Vector3(9.5, 4.2, 4.0), Vector3(-3, 1.0, -10), Vector3(0, 0.1, -6)],
	["arena2", Vector3(-9, 3.4, -31.5), Vector3(5, 1.2, -45), Vector3(0, 0.1, -40)],
	["arena3", Vector3(0, 3.2, -63.0), Vector3(0, 4.0, -88), Vector3(0, 0.1, -74)]]

func sc_views() -> void:
	await load_mission()
	var cam := Camera3D.new()
	cam.fov = 65
	add_child(cam)
	for v in VIEWS:
		mc.next_arena = 9   # nothing starts
		player.global_position = v[3]
		cam.global_position = v[1]
		cam.look_at(v[2])
		cam.make_current()
		await frames(30)
		await snap("view_%s" % v[0])
	cam.queue_free()
	await enter_arena(0, 200)
	await snap("view_gameplay")

func sc_enemies() -> void:
	for type in ["rusher", "winder", "bailiff", "pinger"]:
		await load_mission()
		mc.next_arena = 9
		player.global_position = Vector3(0, 0.1, -2)
		var sp := m.get_node("WaveSpawner") as WaveSpawner
		var e := sp.spawn_enemy(type, Vector3(1.2, 0, -5.0 if type != "pinger" else -8.0), false)
		var cam := Camera3D.new()
		cam.fov = 50
		m.add_child(cam)
		cam.global_position = Vector3(4.5, 2.6, -2.0)
		cam.look_at(Vector3(1.0, 1.4 if type != "pinger" else 2.2, -5.5 if type != "pinger" else -8.0))
		cam.make_current()
		await frames(50)
		e.attack_cooldown = 99.0
		var mv: MoveData = e.data.lunge if type == "bailiff" else e.data.swipe
		e.change_state(&"windup", {"move": mv})
		await frames(int(mv.startup_s * 60) - 6)
		await snap("enemy_%s" % type)

func free_cam(pos: Vector3, look: Vector3) -> Camera3D:
	var cam := Camera3D.new()
	cam.fov = 60
	m.add_child(cam)
	cam.global_position = pos
	cam.look_at(look)
	cam.make_current()
	return cam

func sc_boss() -> void:
	await load_mission()
	mc.current_arena = 2
	mc.next_arena = 9
	player.global_position = Vector3(0, 0.1, -72)
	mc.story.start_boss()
	var b := mc.story.boss
	b.attack_cooldown = 99.0
	await frames(100)
	var cam := free_cam(Vector3(4.0, 3.0, -74.0), Vector3(-0.5, 2.0, -82))
	await snap("boss_intro")
	b.phase = 3
	b.start_attack_named("midnight")
	cam.global_position = Vector3(0, 11.0, -62)
	cam.look_at(Vector3(0, 0, -76))
	await frames(75)
	await snap("boss_midnight")

func sc_story() -> void:
	await load_mission()
	await frames(40)
	await snap("story_intro")
	await enter_arena(0, 100)
	await snap("story_arena1")
	(m.get_node("WaveSpawner") as WaveSpawner).stop()
	(m.get_node("WaveSpawner") as WaveSpawner).clear_all()
	mc.next_arena = 1
	mc.state = &"between"
	mc.story._on_arena_cleared(0)
	mc.set_gate(2, true, true)
	mc.set_gate(3, true, true)
	player.global_position = Vector3(0, 0.1, -16)
	await frames(70)
	await snap("story_courier")

func sc_economy() -> void:
	await load_mission()
	Save.model.chips = 1500
	await enter_arena(0, 100)
	TimeDebt.seconds = 0.0
	TimeDebt.debt = 6.5
	mc.loot.collect("rush")
	mc.loot.collect("golden")
	await frames(20)
	await snap("eco_hud_debt")
	var menu := PauseMenu.open(mc)
	await get_tree().process_frame
	await get_tree().process_frame
	await snap("eco_pause")
	menu.close()
	var shop := Shop.open(mc)
	await get_tree().process_frame
	await get_tree().process_frame
	await snap("eco_shop")
	shop.show_tab(1)
	await get_tree().process_frame
	await get_tree().process_frame
	await snap("eco_shop_moves")
	shop.close()

func sc_spot() -> void:
	await load_mission()
	player.global_position = Vector3(9.7, 0.1, -76.4)
	free_cam(Vector3(13.1, 2.9, -77.0), Vector3(9.7, 1.2, -76.4))
	await frames(40)
	await snap("spot_cam")
	free_cam(Vector3(5.0, 4.0, -72.0), Vector3(11.0, 1.0, -77.0))
	await frames(10)
	await snap("spot_side")
	var space := player.get_world_3d().direct_space_state
	for y in [0.3, 1.2, 2.2, 2.9]:
		var q := PhysicsRayQueryParameters3D.create(Vector3(9.7, y, -76.4), Vector3(13.5, y, -77.0), 0xffffffff)
		q.exclude = [player.get_rid()]
		var r := space.intersect_ray(q)
		print("RAY y=", y, " ", "" if r.is_empty() else str(r["collider"].get_parent().name, "/", r["collider"].name, " layer=", r["collider"].collision_layer, " at ", r["position"]))

func sc_lift() -> void:
	await load_mission()
	var rig := m.get_node("CameraRig") as CameraRig
	var i := 0
	for spot in [Vector3(9.7, 0.1, -76.4), Vector3(8.6, 0.1, -76.4), Vector3(9.7, 0.1, -75.6)]:
		player.global_position = spot
		for f in 90:
			rig.yaw = PI / 2
			rig._idle_input_t = 0.0
			await frames(1)
		await snap("lift_%d" % i)
		i += 1
