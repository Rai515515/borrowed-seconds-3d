extends Node3D
## Pictures of Duet's batches 4 to 7 as the game uses them. Saves to $SHOT_OUT.
var out := OS.get_environment("SHOT_OUT")
var cam: Camera3D

func shot(n: String, from: Vector3, to: Vector3, fov: float = 45.0) -> void:
	cam.fov = fov
	cam.look_at_from_position(from, to)
	cam.current = true
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.9)

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func fig(path: String, x: float, z: float = 0.0) -> PlayerVisual:
	var p := (load("res://player/visual/player_visual.tscn") as PackedScene).instantiate() as PlayerVisual
	p.model = load(path)
	p.rotation.y = PI
	add_child(p)
	p.position = Vector3(x, 0, z)
	return p

func _ready() -> void:
	var we := WorldEnvironment.new()
	we.environment = load("res://data/night_env.tres")
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 25, 0)
	sun.light_energy = 1.1
	add_child(sun)
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.28, 0.29, 0.33)
	pm.material = fm
	floor_.mesh = pm
	add_child(floor_)
	cam = Camera3D.new()
	add_child(cam)
	var row := [["ito", ""], ["citizen_b", "wife"], ["citizen_a", "child"], ["citizen_a", ""], ["citizen_b", ""], ["citizen_c", ""], ["citizen_d", ""], ["clerk", ""], ["citizen_b", "mara_real"], ["citizen_a", "orin"], ["citizen_a", "oru"], ["citizen_b", "ilse"]]
	var ns: Array = []
	for i in row.size():
		var n := HubNpc.spawn(row[i][0], row[i][1])
		add_child(n)
		n.position = Vector3(-6.0 + i * 1.1, 0, 0)
		if row[i][1] == "child":
			n.scale = Vector3.ONE * 0.68
		ns.append(n)
	await wait(0.5)
	await shot("people_a", Vector3(-3.2, 1.6, 5.2), Vector3(-3.2, 0.95, 0))
	await shot("people_b", Vector3(3.2, 1.6, 5.2), Vector3(3.2, 0.95, 0))
	for n in ns:
		n.queue_free()
	# hero: fists and pistol
	var a := fig("res://assets/models/debtor/bs3d_hero_debtor.glb", -1.3)
	a.weapon = null
	a.show_fists(true)
	a.play_move(&"B3_Gauntlet_1", 0.2, 0.2, 1.0)
	var b := fig("res://assets/models/debtor/bs3d_hero_debtor.glb", 1.3)
	b.play(&"Jog_Fwd")
	await wait(0.2)
	a.anim.speed_scale = 0.0
	b.show_gun(Vector3(0.35, 0, 1).normalized())
	await shot("hero_hands", Vector3(0, 1.6, 4.2), Vector3(0, 1.1, 0))
	b.show_gun(Vector3(0.35, 0, 1).normalized())
	await shot("hero_gun_side", Vector3(3.4, 1.5, 1.6), Vector3(1.3, 1.1, 0.2), 35)
	a.play(&"Idle")
	a.anim.speed_scale = 1.0
	await wait(0.3)
	await shot("hero_fists_idle", Vector3(-2.6, 1.6, 2.4), Vector3(-1.3, 1.1, 0), 40)
	a.queue_free()
	b.queue_free()
	# props
	var ps: Array = []
	for d in [["relay", -7.0], ["relay", -4.5], ["pod", -1.5], ["pod", 1.0], ["wall", 5.0]]:
		var at := Node3D.new()
		add_child(at)
		at.position = Vector3(d[1], 0, 0)
		var t := MissionTarget.make(d[0], self, at)
		ps.append(t)
		if d[0] == "pod":
			var w := HubNpc.spawn("citizen_b", "wife")
			t.add_child(w)
			w.position.y = 0.26
	await wait(0.2)
	ps[1]._break_model()
	ps[3]._break_model()
	await wait(0.8)
	await shot("props_a", Vector3(-3.0, 2.2, 6.5), Vector3(-3.0, 1.2, 0), 60)
	ps[4]._hit_from = Vector3.BACK
	await shot("wall_whole", Vector3(5.0, 1.9, 6.5), Vector3(5.0, 1.6, 0), 45)
	ps[4]._break_model()
	await wait(0.9)
	await shot("wall_broken", Vector3(5.0, 1.9, 6.5), Vector3(5.0, 1.2, 0), 45)
	for t in ps:
		t.queue_free()
	var g := TimeGate.new()
	add_child(g)
	var c := (load("res://assets/models/props/bs3d_prop_chip_cache.glb") as PackedScene).instantiate() as Node3D
	add_child(c)
	c.position = Vector3(3.2, 0, 1)
	(c.find_child("cache_lid", true, false) as Node3D).rotation.x = -1.9
	var rx := Node3D.new()
	await shot("gate_cache", Vector3(1.0, 1.9, 6.5), Vector3(0.8, 1.4, 0), 50)
	rx.free()
	g.queue_free()
	c.queue_free()
	get_tree().quit()
