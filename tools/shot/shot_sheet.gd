extends Node3D
## Contact sheet of models by path, idle pose, in the game's own renderer. SHEET="path|path" OUT=file HEAD=1 for close-ups, CLIP=name.
func _ready() -> void:
	var list := OS.get_environment("SHEET").split("|")
	var head := OS.get_environment("HEAD") == "1"
	var clip := OS.get_environment("CLIP") if OS.get_environment("CLIP") != "" else "Idle"
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.10, 0.11, 0.15)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.75, 0.9)
	e.ambient_light_energy = 0.6
	e.glow_enabled = true
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 150 if OS.get_environment("BACK") != "1" else -30, 0)
	add_child(sun)
	var step := 0.75 if head else float(OS.get_environment("STEP")) if OS.get_environment("STEP") != "" else 2.0
	for i in list.size():
		var x := (i - (list.size() - 1) * 0.5) * step
		var n: Node3D
		if list[i].contains("/kit:"):
			continue
		var ps := load(list[i]) as PackedScene
		var v := (load("res://player/visual/player_visual.tscn") as PackedScene).instantiate() as PlayerVisual
		v.model = ps
		add_child(v)
		n = v
		n.position.x = x
		n.rotation.y = 0.35
		v.play(StringName(clip))
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 30
	var w := maxf(list.size() * step, 2.6)
	var h := 1.55 if head else 0.95
	cam.look_at_from_position(Vector3(0, h + 0.1, -w * 1.08 - (0.4 if head else 1.0)), Vector3(0, h, 0))
	for i in 40:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT"), 0.88)
	get_tree().quit()
