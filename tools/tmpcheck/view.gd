extends Node
## temp: in-game model screenshot. Args: <rusher|winder|mara> 
var who := "rusher"
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		who = a[0]
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
	get_tree().current_scene = null
	Save.reset()
	TimeDebt.reset_run(10.0, 10.0)
	TimeDebt.debt = 0.0
	if who == "mara":
		await shot_mara()
	else:
		await shot_enemy(who)
	get_tree().quit()

func shot_enemy(kind: String) -> void:
	get_tree().change_scene_to_file("res://levels/missions/mission_01.tscn")
	for i in 120:
		await get_tree().process_frame
		if get_tree().current_scene != null:
			break
	var scene := get_tree().current_scene
	await get_tree().process_frame
	var p: Player = scene.get_node("Player")
	var rig = scene.get_node("CameraRig")
	p.input.simulated = true
	p.global_position = Vector3(-2.6, 0.05, 13.0)
	p.velocity = Vector3.ZERO
	p.snap_face(Vector3(0, 0, -1))
	rig.set_process(false)
	rig.set_physics_process(false)
	rig.global_position = p.global_position + Vector3(0, rig.pivot_height, 0)
	for i in 150:
		await get_tree().process_frame   # let the title card fade
	var path := "res://enemies/clocker/%s.tscn" % kind
	var e: Clocker = (load(path) as PackedScene).instantiate()
	scene.get_node("Enemies").add_child(e)
	e.global_position = Vector3(0.0, 0.05, 9.3)
	var d2 := p.global_position - e.global_position
	e.pivot.rotation.y = atan2(-d2.x, -d2.z)  # face the player/camera
	e.visual.anim.play("Idle")
	# telegraph on for the shot (the glow read-out)
	if kind == "winder":
		e.visual.anim.play("Idle")
	for i in 3:
		await get_tree().process_frame
	e.set_frozen(true)
	e.visual.set_telegraph(0.85 if kind == "rusher" else 0.6)
	var arm: SpringArm3D = rig.get_node("Arm") as SpringArm3D
	arm.spring_length = 2.3
	arm.position = Vector3.ZERO
	arm.rotation.x = -0.10
	rig.global_position = e.global_position + Vector3(0, 1.0, 0)
	rig.rotation = Vector3(0, 0.4, 0)
	for i in 12:
		await get_tree().process_frame
	arm.spring_length = 2.3
	arm.rotation.x = -0.10
	rig.global_position = e.global_position + Vector3(0, 1.0, 0)
	rig.rotation = Vector3(0, 0.4, 0)
	await get_tree().process_frame
	var cam: Camera3D = arm.get_node("Camera") as Camera3D
	print("cam at ", cam.global_position, " current=", cam.current, " enemy=", e.global_position)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := "res://build/review/%s_ingame.png" % kind
	img.save_png(out)
	print("saved ", out, " ", img.get_size(), " enemy at ", e.global_position, " player ", p.global_position)

func shot_mara() -> void:
	get_tree().change_scene_to_file("res://levels/hub/hub.tscn")
	for i in 120:
		await get_tree().process_frame
		if get_tree().current_scene != null:
			break
	var hub := get_tree().current_scene
	await get_tree().process_frame
	var p: Player = hub.get_node("Player")
	p.input.simulated = true
	p.global_position = Vector3(-10.5, 0.05, 12.6)
	p.velocity = Vector3.ZERO
	p.snap_face(Vector3(0, 0, -1))
	hub.rig.global_position = p.global_position + Vector3(0, hub.rig.pivot_height, 0)
	hub.rig.yaw = 0.0
	hub.rig.pitch = hub.rig.default_pitch - 0.05
	for i in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://build/review/mara_ingame.png")
	print("saved mara")
