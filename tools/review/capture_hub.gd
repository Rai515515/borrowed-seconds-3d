extends Node
## Review tool (needs a window): hub + rank-return shots from the real gameplay camera.
##   REVIEW_OUT=build/review/before godot --path . --audio-driver Dummy res://tools/review/capture_hub.tscn
var out_dir: String = "res://build/review/before"
var hub: Node
var player: Player

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func snap(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, name_])
	print("shot ", name_)

func load_hub(fresh: bool) -> void:
	if hub != null:
		hub.queue_free()
		await frames(3)
	if fresh:
		Save.reset()
		TimeDebt.reset_run(10.0, 10.0)
	hub = (load("res://levels/hub/hub.tscn") as PackedScene).instantiate()
	add_child(hub)
	player = hub.get_node("Player")
	player.input.simulated = true
	await frames(20)

func place(pos: Vector3, face: Vector3) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player.snap_face(face)
	var d := Vector2(face.x, face.z).normalized()
	hub.rig.global_position = player.global_position + Vector3(0, hub.rig.pivot_height, 0)
	hub.rig.yaw = atan2(-d.x, -d.y)
	hub.rig.pitch = hub.rig.default_pitch

func interact() -> void:
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	hub._unhandled_input(ev)

func wait_sub_clear(max_frames: int = 720) -> void:
	for i in max_frames:
		await get_tree().process_frame
		if not hub.hub_ui.sub_panel.visible:
			return

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.persist = false
	if OS.get_environment("REVIEW_OUT") != "":
		out_dir = "res://" + OS.get_environment("REVIEW_OUT")
	DirAccess.make_dir_recursive_absolute(out_dir)
	DisplayServer.window_set_size(Vector2i(1600, 720))   # phone landscape, 20:9
	await frames(4)
	await load_hub(true)
	place(Vector3(0, 0.05, 11.0), Vector3(0, 0, -1))
	await frames(100)
	await snap("hub_arrival")
	await wait_sub_clear()
	# walking views around the market
	place(Vector3(0, 0.05, 2.0), Vector3(0, 0, -1))
	await frames(40)
	await snap("hub_walk_centre")
	place(Vector3(6.0, 0.05, -6.0), Vector3(-0.5, 0, -1))
	await frames(40)
	await snap("hub_walk_noodle")
	# shop front, from the normal walking camera, and the floor in front of the stall
	place(Vector3(0, 0.05, -10.0), Vector3(0, 0, -1))
	await frames(40)
	await snap("hub_shop_front_far")
	place(Vector3(0, 0.05, -13.4), Vector3(0, 0, -1))
	await frames(40)
	await snap("hub_shop_front_near")
	place(Vector3(0, 0.05, -14.2), Vector3(0, 0, -1))
	await frames(25)
	interact()
	await frames(30)
	await snap("hub_shop_ui")
	for c in hub.get_children():
		if c is Shop:
			c.close()
	await frames(12)
	place(Vector3(3.5, 0.05, -13.4), Vector3(-0.7, 0, -0.7))
	await frames(40)
	await snap("hub_shop_front_side")
	# Mara at every debt level
	place(Vector3(-9.25, 0.05, 9.3), Vector3(-1.25, 0, 1.2))
	for d in [0.0, 4.0, 5.0, 9.0, 10.0]:
		TimeDebt.debt = d
		TimeDebt.seconds = 10.0 if d < 5.0 else 0.0
		await frames(50)
		for k in 3:
			await snap("mara_debt%d_%d" % [int(d), k])
			await frames(13)
	TimeDebt.reset_run(10.0, 10.0)
	# Ito, board, tower, Overtime
	place(Vector3(8.75, 0.05, -11.05), Vector3(1.25, 0, -1.15))
	await frames(40)
	await snap("hub_ito")
	place(Vector3(10.6, 0.05, 0.0), Vector3(1, 0, 0))
	await frames(25)
	interact()
	await frames(30)
	await snap("hub_board_ui")
	for c in hub.get_children():
		if c is MissionBoard:
			c.cards[0].pressed.emit()
			await frames(2)
			c.head_btn.pressed.emit()
	await frames(20)
	place(Vector3(10.6, 0.05, 0.0), Vector3(1, 0, 0))
	await frames(30)
	await snap("hub_board_after")
	place(Vector3(0, 0.05, 14.0), Vector3(0, 0, 1))
	await frames(40)
	await snap("hub_tower_view")
	await load_hub(true)
	place(Vector3(-10.6, 0.05, 0.6), Vector3(-1, 0, -0.35))
	await frames(40)
	await snap("hub_overtime_locked")
	Save.reset()
	Save.model.missions_cleared = 1
	await load_hub(false)
	await frames(150)
	place(Vector3(-9.8, 0.05, 1.0), Vector3(-1, 0, -0.24))
	await frames(30)
	await snap("hub_overtime_open")
	var ot := hub.level.get_node_or_null("overtime_interact") as Node3D
	if ot != null:
		place(ot.global_position + Vector3(1.2, -ot.global_position.y + 0.05, 0.3), Vector3(-1, 0, 0))
		await frames(25)
		interact()
		await frames(20)
		await snap("hub_overtime_ui")
	Save.reset()
	TimeDebt.reset_run(10.0, 10.0)
	print("SHOTS DONE")
	get_tree().quit()
