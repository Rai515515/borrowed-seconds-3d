extends Node
## Texture memory and picture audit (needs a window; use --fixed-fps 60). Measures only; changes no game data on disk.
##   MODE=textures LIST=paths.txt   real imported format and byte size of every texture
##   MODE=place PLACE=hub|m01..m12|low_tide|winders_row|overtime|s5   memory of one place in a fresh process
##   MODE=shots SET=dexter|enemies|boss|hub|street|fx|hud OUT=dir     fixed-camera pictures
const MIX: Array[String] = ["clocker", "rusher", "winder", "bailiff", "pinger", "clocker"]
const TC := preload("res://ui/touch/touch_controls.gd")
const HUB_VIEWS := [
	["arrival", Vector3(0, 2.4, 14.0), Vector3(0, 1.4, 0)],
	["shop", Vector3(0, 2.0, -11.0), Vector3(0, 1.6, -17.6)],
	["board", Vector3(6.5, 2.4, 0.0), Vector3(13.0, 2.6, 0.0)],
	["overtime", Vector3(-6.5, 2.2, 0.0), Vector3(-14.0, 2.0, 0.0)],
	["tower", Vector3(0, 2.6, 7.5), Vector3(0, 3.6, 0)],
	["noodle", Vector3(4.0, 2.2, -6.0), Vector3(10.0, 1.6, -12.2)],
]
var root: Node
var cam: Camera3D
var out := ""

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(1)
	Save.persist = false
	Save.reset()
	out = OS.get_environment("OUT")
	match OS.get_environment("MODE"):
		"textures": _textures()
		"place": await _place(OS.get_environment("PLACE"))
		"shots": await _shots(OS.get_environment("SET"))
	get_tree().quit()

func _textures() -> void:
	for p in FileAccess.get_file_as_string(OS.get_environment("LIST")).split("\n", false):
		var t := load(p) as Texture2D
		if t == null:
			print("TEX\t", p, "\tFAILED")
			continue
		var im := t.get_image()
		if im == null:
			print("TEX\t", p, "\tNOIMAGE")
			continue
		print("TEX\t%s\t%d\t%d\t%d\t%d\t%d" % [p, im.get_width(), im.get_height(), im.get_format(), int(im.has_mipmaps()), im.get_data().size()])

func _scene_path(place: String) -> String:
	if place == "hub": return "res://levels/hub/hub.tscn"
	if place == "s5": return "res://levels/missions/mission_01.tscn"
	if place == "low_tide" or place == "winders_row": return "res://levels/towns/%s.tscn" % place
	if place == "overtime": return "res://levels/overtime/overtime.tscn"
	return "res://levels/missions/mission_%s.tscn" % place.substr(1)

func _open(place: String) -> void:
	TimeDebt.reset_run(10.0, 10.0)
	var t0 := Time.get_ticks_msec()
	root = (load(_scene_path(place)) as PackedScene).instantiate()
	add_child(root)
	print("LOADMS\t%s\t%d" % [place, Time.get_ticks_msec() - t0])
	await frames(20)
	var p := root.get_node_or_null("Player") as Player
	if p != null:
		p.health.max_health = 1000000.0
		p.health.heal_full()

func _arena(idx: int, types: Array, radius: float) -> Node3D:
	var mc := root.get_node("MissionController") as MissionController
	mc.state = &"between"
	mc.next_arena = 99
	mc.current_arena = idx
	var z := mc.level.get_node("arena_%02d_zone" % (idx + 1)) as Node3D
	(root.get_node("Player") as Node3D).global_position = z.global_position + Vector3(0, 0.1, 6)
	for i in types.size():
		var a := TAU * i / types.size()
		mc.spawner.spawn_enemy(types[i], z.global_position + Vector3(cos(a) * radius, 0, sin(a) * radius))
	return z

func _mem(label: String) -> void:
	print("MEM\t%s\ttexture %.1f\tvideo %.1f\tbuffer %.1f\tstatic %.1f" % [label,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])

func _place(place: String) -> void:
	await frames(5)
	_mem("empty")
	await _open(place)
	if root.has_node("MissionController") and place != "overtime":
		if place == "s5":
			_arena(2, MIX, 4.0)
		else:
			_arena(0, MIX, 4.0)
	await frames(40)
	_mem(place)
	# which imported textures are resident: the real ranked list of contributors for this place
	for path in FileAccess.get_file_as_string(OS.get_environment("LIST")).split("\n", false):
		if ResourceLoader.has_cached(path):
			var im := (load(path) as Texture2D).get_image()
			if im != null:
				print("LOADED\t%s\t%d\t%d\t%d\t%d" % [path, im.get_width(), im.get_height(), im.get_format(), im.get_data().size()])

func _look(from: Vector3, to: Vector3, fov: float = 60.0) -> void:
	if cam == null:
		cam = Camera3D.new()
		add_child(cam)
	cam.fov = fov
	cam.global_position = from
	cam.look_at(to)
	cam.make_current()

func _shot(id: String) -> void:
	get_viewport().disable_3d = false # the hub opens on the prologue film, which switches 3D off
	await frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(id + ".png"))
	print("SHOT ", id)

func _hide_hud() -> void:
	var h := root.get_node_or_null("Hud")
	if h != null: h.set("visible", false)

func _freeze() -> void:
	root.process_mode = Node.PROCESS_MODE_DISABLED

## Characters stood in a row in the mission street, camera in front at chest height.
func _row(paths: Array, z: Vector3, gap: float) -> Array:
	var made: Array = []
	for i in paths.size():
		var n := (load(paths[i]) as PackedScene).instantiate() as Node3D
		add_child(n)
		n.global_position = z + Vector3((i - (paths.size() - 1) * 0.5) * gap, 0, 0)
		made.append(n)
	return made

func _model(id: String, kind: String = "enemy") -> String:
	return "res://assets/models/%s/bs3d_%s_%s.glb" % [id, kind, id]

func _studio_light(at: Vector3) -> void:
	var l := OmniLight3D.new()
	add_child(l)
	l.global_position = at
	l.light_energy = 2.0
	l.omni_range = 9.0

func _shots(which: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	if which == "hub":
		await _open("hub")
		_hide_hud()
		await frames(70)
		_freeze()
		for c in root.find_children("*", "CanvasLayer", true, false): c.set("visible", false)
		for v in HUB_VIEWS:
			_look(v[1], v[2])
			await _shot("hub_" + v[0])
		return
	TC.force = which == "hud"
	await _open("m05" if which == "boss" else "m01")
	await frames(40)
	var player := root.get_node("Player") as Player
	var mc := root.get_node("MissionController") as MissionController
	if which == "hud":
		_arena(2, MIX, 4.0)
		await frames(75)
		await _shot("hud_gameplay")
		return
	if which == "fx":
		var z := _arena(2, MIX, 3.0)
		await frames(75)
		var c := player.global_position
		for i in 3:
			HitSpark.spawn(root, c + Vector3(-1.2 + 1.2 * i, 1.2, -1.5), Color(0.2, 0.95, 1.0), 2.0)
		await frames(4)
		await _shot("combat_effects")
		return
	_hide_hud()
	var zone := mc.level.get_node("arena_01_zone") as Node3D
	var base := Vector3(zone.global_position.x, player.global_position.y, zone.global_position.z)
	if which == "street":
		_freeze()
		player.visible = false
		var i := 0
		for a in [0, 2, 4]:
			var zz := mc.level.get_node_or_null("arena_%02d_zone" % (a + 1)) as Node3D
			if zz == null: continue
			mc.current_arena = a
			player.global_position = zz.global_position
			root.process_mode = Node.PROCESS_MODE_INHERIT
			await frames(20)
			_freeze()
			_look(zz.global_position + Vector3(0, 2.6, 9.0), zz.global_position + Vector3(0, 1.8, -4.0), 70.0)
			await _shot("street_arena%d" % (a + 1))
			_look(zz.global_position + Vector3(-1.0, 1.8, 1.0), zz.global_position + Vector3(7.0, 2.4, -2.0), 65.0)
			await _shot("street_arena%d_side" % (a + 1))
		return
	await frames(10)
	_freeze()
	player.visible = which == "dexter"
	if which == "dexter":
		var p := player.global_position
		var f := -player.global_transform.basis.z
		var vis := player.get_node_or_null("Pivot/Visual") as Node3D
		if vis != null: f = -vis.global_transform.basis.z
		_studio_light(p + f * 2.0 + Vector3(1.0, 2.4, 0))
		_look(p + f * 2.6 + Vector3(0, 1.15, 0), p + Vector3(0, 0.95, 0), 45.0)
		await _shot("dexter_front")
		_look(p - f * 2.6 + Vector3(0, 1.3, 0), p + Vector3(0, 0.95, 0), 45.0)
		await _shot("dexter_back")
		_look(p + f * 0.9 + Vector3(0, 1.62, 0), p + Vector3(0, 1.55, 0), 40.0)
		await _shot("dexter_face")
		return
	var groups: Array = []
	if which == "enemies":
		groups = [["enemies_a", [_model("clocker"), _model("rusher"), _model("winder"), _model("bailiff"), _model("pinger")]],
			["enemies_b", [_model("courier"), _model("cuckoo"), _model("deckhand"), _model("harpooner"), _model("lancer"), _model("mender")]],
			["bosses", [_model("collector", "boss"), _model("echo", "boss"), _model("foreman", "boss"), _model("harbourmaster", "boss")]]]
	elif which == "boss":
		groups = [["m5_boss", [_model("pawnbroker", "boss")]]]
	for g in groups:
		var paths: Array = g[1].filter(func(p: String) -> bool:
			if not ResourceLoader.exists(p): print("MISSING ", p)
			return ResourceLoader.exists(p))
		if paths.is_empty(): continue
		var made := _row(paths, base, 1.5)
		var light := OmniLight3D.new()
		add_child(light)
		light.global_position = base + Vector3(0, 3.0, 3.0)
		light.light_energy = 2.0
		light.omni_range = 10.0
		var dist := 3.4 if paths.size() == 1 else 2.2 + paths.size() * 0.75
		_look(base + Vector3(0, 1.4, dist), base + Vector3(0, 1.0, 0), 50.0)
		await frames(10)
		await _shot(g[0])
		if which == "boss":
			_look(base + Vector3(0.9, 1.9, 1.6), base + Vector3(0, 1.6, 0), 45.0)
			await _shot("m5_boss_close")
		for n in made: n.queue_free()
		light.queue_free()
		await frames(3)
