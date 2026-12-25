extends Node3D
## Row of every piece of a level kit. KIT=path OUT=file
func _ready() -> void:
	var src := (load(OS.get_environment("KIT")) as PackedScene).instantiate() as Node3D
	add_child(src)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.12, 0.13, 0.18)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.75, 0.9)
	e.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 25, 0)
	add_child(sun)
	var x := 0.0
	for n in src.get_children():
		if n is MeshInstance3D:
			var b := (n as MeshInstance3D).mesh.get_aabb()
			print(n.name, " min ", b.position.snappedf(0.01), " size ", b.size.snappedf(0.01), " at ", (n as Node3D).position.snappedf(0.01))
			(n as Node3D).position = Vector3(x - b.position.x, 0, 0)
			x += b.size.x + 0.6
		else:
			print("   ", n.name, " ", n.get_class(), " ", (n as Node3D).position.snappedf(0.01), " child ", (n.get_child(0) as Node3D).position.snappedf(0.01) if n.get_child_count() > 0 else "")
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 20
	cam.look_at_from_position(Vector3(x * 0.5, 6, x * 1.55 + 6), Vector3(x * 0.5, 4, 0))
	for i in 30:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT"), 0.9)
	get_tree().quit()
