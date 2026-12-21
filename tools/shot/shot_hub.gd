extends Node
## H18 dev tool: windowed hub screenshots. `godot --path . res://tools/shot/shot_hub.tscn`
## Writes docs/screens/draft3/hub_*.png (arrival, shop, board, Mara, Ito, tower screen, Overtime locked/open).
const OUT := "res://docs/screens/draft3/%s.png"
var hub: Node
var player: Player

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func snap(name_: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(OUT % name_)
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

func find_shop() -> Node:
	for c in hub.get_children():
		if c is Shop:
			return c
	return null

func find_board() -> Node:
	for c in hub.get_children():
		if c is MissionBoard:
			return c
	return null

func wait_sub_clear(max_frames: int = 720) -> void:
	for i in max_frames:
		await get_tree().process_frame
		if not hub.hub_ui.sub_panel.visible:
			return

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.persist = false
	# arrival
	await load_hub(true)
	place(Vector3(0, 0.05, 11.0), Vector3(0, 0, -1))
	await frames(100)
	await snap("hub_arrival")
	# Mara talking (arrival lines drained first)
	await wait_sub_clear()
	place(Vector3(-9.25, 0.05, 9.3), Vector3(-1.25, 0, 1.2))
	await frames(30)
	print("mara prompt: '", hub.prompt.text, "' visible=", hub.prompt.visible)
	interact()
	await frames(90)
	print("mara sub: ", hub.hub_ui.sub_text.text)
	await snap("hub_mara")
	# Ito talking
	await wait_sub_clear()
	place(Vector3(8.75, 0.05, -11.05), Vector3(1.25, 0, -1.15))
	await frames(30)
	print("ito prompt: '", hub.prompt.text, "' visible=", hub.prompt.visible)
	interact()
	await frames(90)
	print("ito sub: ", hub.hub_ui.sub_text.text)
	await snap("hub_ito")
	# shop open
	await wait_sub_clear()
	place(Vector3(0, 0.05, -14.2), Vector3(0, 0, -1))
	await frames(25)
	print("shop prompt: '", hub.prompt.text, "' visible=", hub.prompt.visible)
	interact()
	await frames(30)
	await snap("hub_shop")
	var shop := find_shop()
	if shop != null:
		shop.close()
		await frames(12)
	# board open
	place(Vector3(10.6, 0.05, 0.0), Vector3(1, 0, 0))
	await frames(25)
	print("board prompt: '", hub.prompt.text, "' visible=", hub.prompt.visible)
	interact()
	await frames(30)
	await snap("hub_board")
	var board := find_board()
	if board != null:
		board.cards[0].pressed.emit()
		await frames(2)
		board.head_btn.pressed.emit()
		await frames(12)
	print("after head out: paused=", get_tree().paused, " objective=", hub.objective)
	# tower screen (free camera close-up of debt_display)
	var d := hub.level.get_node("debt_display") as MeshInstance3D
	var c := d.global_transform * d.mesh.get_aabb().get_center()
	print("debt_display centre ", c)
	var cam := Camera3D.new()
	cam.fov = 42.0
	add_child(cam)
	cam.look_at_from_position(c + Vector3(0, 0.1, 6.2), c + Vector3(0, 0.1, 0), Vector3.UP)
	cam.current = true
	await frames(12)
	await snap("hub_tower_screen")
	cam.queue_free()
	hub.rig.cam.current = true
	# Overtime locked (fresh save, gate closed)
	await load_hub(true)
	place(Vector3(-10.6, 0.05, 0.6), Vector3(-1, 0, -0.35))
	await frames(40)
	print("prompt locked: '", hub.prompt.text, "' visible=", hub.prompt.visible)
	await snap("hub_overtime_locked")
	# Overtime open (first clear done -> gate rise beat on load)
	Save.reset()
	TimeDebt.reset_run(10.0, 10.0)
	Save.model.missions_cleared = 1
	await load_hub(false)
	await frames(150)
	print("gate y=", hub.gate.position.y, " beating=", hub._beating)
	place(Vector3(-9.8, 0.05, 1.0), Vector3(-1, 0, -0.24))
	await frames(30)
	await snap("hub_overtime_open")
	Save.reset()
	TimeDebt.reset_run(10.0, 10.0)
	print("SHOTS DONE")
	get_tree().quit()
