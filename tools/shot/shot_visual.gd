extends Node3D
## Dev helper (needs a window): godot --path . res://tools/shot/shot_visual.tscn -- debtor|clocker
## Saves posed close-ups to build/shots/.
var vis: PlayerVisual
var frame := 0
var who := "debtor"
var poses: Array = [["Sword_Attack", 0.30], ["Sword_Attack", 0.45], ["Idle", 0.0], ["Pistol_Shoot", 0.2]]
var pi := 0

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		who = a[0]
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.05, 0.06, 0.1)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.65, 0.8)
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-40, 30, 0)
	add_child(l)
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(1.6, 1.3, -2.4)
	cam.look_at_from_position(cam.position, Vector3(0, 1.0, 0))
	vis = PlayerVisual.new()
	if who == "clocker":
		vis.model = load("res://assets/models/clocker/bs3d_enemy_clocker.glb")
	else:
		vis.weapon = load("res://assets/models/chrono_blade/bs3d_weapon_chrono_blade.glb")
	add_child(vis)
	if who == "clocker":
		poses = [["Idle", 0.0], ["Sword_Attack", 0.3], ["Sword_Attack", 0.45]]

func _process(_d: float) -> void:
	frame += 1
	if frame % 12 == 1 and pi < poses.size():
		var p: Array = poses[pi]
		vis.anim.play(p[0])
		vis.anim.seek(p[1], true)
		vis.anim.pause()
		if who == "clocker" and pi == 2:
			vis.set_telegraph(1.0)
	if frame % 12 == 10 and pi < poses.size():
		get_viewport().get_texture().get_image().save_png("res://build/shots/%s_%d.png" % [who, pi])
		pi += 1
	if pi >= poses.size():
		get_tree().quit()
