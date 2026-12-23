extends Node
## Pictures of Missions 2-5 and Overtime (needs a window). Saves to $SHOT_OUT.
var out := OS.get_environment("SHOT_OUT")
var m: Node
var mc: MissionController
var p: Player

func wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func save(n: String) -> void:
	await RenderingServer.frame_post_draw
	print(n, " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])

func open(path: String) -> void:
	if m != null:
		m.queue_free()
		await wait(3)
	m = (load(path) as PackedScene).instantiate()
	add_child(m)
	mc = m.get_node("MissionController")
	p = m.get_node("Player")
	p.input.simulated = true
	await wait(8)
	mc.next_arena = 9
	mc.hud.hide_banner_now()
	mc.hud._lines.clear()

func at(n: String, x: float, y: float, yaw: float = 0.0, z: float = INF) -> void:
	var pos := Vector3(x, 0, -y)
	pos.y = (mc.floor_y(pos + Vector3(0, 8, 0)) if z == INF else z) + 0.05
	p.global_position = pos
	p.velocity = Vector3.ZERO
	mc.rig.yaw = yaw
	p.snap_face(Vector3(0, 0, -1).rotated(Vector3.UP, yaw))
	await wait(45)
	await save(n)

func _ready() -> void:
	seed(5)
	Save.reset()
	await open("res://levels/missions/mission_02.tscn")
	await at("m2_a1", 2, -3)
	await at("m2_gap", 0, 17.5)
	await at("m2_a2", 0, 40)
	await at("m2_a3", 0, 80)
	await open("res://levels/missions/mission_03.tscn")
	await at("m3_a2", 0, 32)
	p.set_weapon(&"gauntlets")
	Save.model.moves["gauntlets"] = true
	p.set_weapon(&"gauntlets")
	await at("m3_vault", 0, 88)
	await open("res://levels/missions/mission_04.tscn")
	await at("m4_a2", 0, 32)
	await at("m4_a4", 0, 100)
	await open("res://levels/missions/mission_05.tscn")
	await at("m5_street", 0, -16)
	for r in ["Rain0", "Rain1"]:
		(mc.rig.get_node("Arm/Camera/" + r) as Node3D).visible = false
	await at("m5_tower", 0, 50.5, 0.0, 0.1)
	mc.current_arena = 0
	mc.story.start_boss()
	await wait(150)
	var b := mc.story.boss
	b.global_position = Vector3(0, 0.4, -57)
	b.forced_attack = "sweep"
	b.start_attack_named("sweep")
	await wait(50)
	await save("m5_boss")
	await open("res://levels/overtime/overtime.tscn")
	await at("overtime", 0, 3)
	get_tree().quit()
