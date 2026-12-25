extends Node3D
func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X if OS.get_environment("AA") == "1" else Viewport.MSAA_DISABLED
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.10, 0.11, 0.15)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.75, 0.9)
	e.ambient_light_energy = 0.5
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 140, 0)
	add_child(sun)
	var list := OS.get_environment("SHEET").split("|")
	var i := 0
	for f in list:
		for c in ["REST", "Idle", "U2_Idle_Talking_Loop"]:
			var v := (load("res://player/visual/player_visual.tscn") as PackedScene).instantiate() as PlayerVisual
			v.model = load(f)
			add_child(v)
			v.position.x = i * 1.5
			if c != "REST":
				v.play(StringName(c))
			i += 1
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 24
	var mx := (i - 1) * 0.75
	cam.look_at_from_position(Vector3(mx, 1.35, -i * 1.62), Vector3(mx, 1.3, 0))
	for k in 45:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT"), 0.92)
	get_tree().quit()
