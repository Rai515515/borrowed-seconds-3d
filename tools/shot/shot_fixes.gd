extends Node
## Before/after pictures for the camera, boss title and pop word fixes (needs a window). Saves to $SHOT_OUT.
## godot --path . --fixed-fps 60 res://tools/shot/shot_fixes.tscn
var out := OS.get_environment("SHOT_OUT")

func wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func save(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n)

func _ready() -> void:
	seed(7)
	var m: Node = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	var mc: MissionController = m.get_node("MissionController")
	var player: Player = m.get_node("Player")
	var rig: CameraRig = m.get_node("CameraRig")
	player.input.simulated = true
	await wait(20)
	mc.next_arena = 9
	mc.hud.hide_banner_now()
	mc.hud._lines.clear()
	# a 0.25 s dodge toward the alley wall, three camera angles
	var body := CharacterBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 0
	add_child(body)
	for k in 3:
		player.global_position = Vector3(2.6, 0.05, -24)
		body.global_position = player.global_position
		body.velocity = Vector3.ZERO
		rig.target = body
		rig.yaw = [0.0, PI / 2, PI][k]
		await wait(40)
		body.velocity = Vector3(12, 0, 0)
		await wait(15)
		await save("alley_%d" % k)
	rig.target = player
	# pop words on one spot
	player.global_position = Vector3(0, 0.05, -72)
	rig.yaw = 0.0
	await wait(60)
	PopText.spawn(get_tree().current_scene, player.global_position + Vector3(0, 2.2, 0), "GOLDEN MINUTE", Color(1.0, 0.85, 0.2))
	PopText.spawn(get_tree().current_scene, player.global_position + Vector3(0, 2.3, 0), "SECOND SAVED", Color(0.3, 1.0, 1.0))
	await wait(6)
	await save("pops")
	await wait(60)
	mc.current_arena = 2
	mc.story.start_boss()
	mc.story.boss.attack_cooldown = 99.0
	await wait(50)
	await save("boss_title")
	await wait(80)
	await save("boss_bar")
	get_tree().quit()
