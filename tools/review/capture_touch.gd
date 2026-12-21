extends Node
## Review tool (needs a window): touch layer on the real game at 16:9 and 20:9.
##   REVIEW_OUT=build/review/touch godot --path . --audio-driver Dummy res://tools/review/capture_touch.tscn
const TC := preload("res://ui/touch/touch_controls.gd")
var out_dir: String = "res://build/review/touch"

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func snap(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, name_])
	print("shot ", name_)

func press(tc: Node, id: String, down: bool, idx: int = 1) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = tc.rects[id]["c"]
	ev.pressed = down
	tc._input(ev)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.persist = false
	TC.force = true
	TC.dpi_override = 270.0
	if OS.get_environment("REVIEW_OUT") != "":
		out_dir = "res://" + OS.get_environment("REVIEW_OUT")
	DirAccess.make_dir_recursive_absolute(out_dir)
	for size in [Vector2i(1280, 720), Vector2i(1600, 720)]:
		var tag := "16x9" if size.x == 1280 else "20x9"
		DisplayServer.window_set_size(size)
		await frames(6)
		# --- mission: stick + attack held, HUD full
		Save.reset()
		TimeDebt.reset_run(10.0, 10.0)
		var m := (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
		add_child(m)
		await frames(90)
		var player: Player = m.get_node("Player")
		var tc: Node = player.get_node("TouchControls")
		var hud: Hud = m.get_node("Hud")
		hud.debug_stress()
		await frames(10)
		await snap("m1_idle_" + tag)
		var t := InputEventScreenTouch.new()
		t.index = 2
		t.position = Vector2(220, 520)
		t.pressed = true
		tc._input(t)
		var d := InputEventScreenDrag.new()
		d.index = 2
		d.position = Vector2(300, 460)
		d.relative = Vector2(80, -60)
		tc._input(d)
		press(tc, "attack", true, 3)
		await frames(12)
		await snap("m1_stick_attack_" + tag)
		tc.release_all()
		# pause menu
		press(tc, "pause", true, 4)
		await frames(3)
		press(tc, "pause", false, 4)
		await frames(20)
		await snap("m1_pause_" + tag)
		get_tree().paused = false
		for c in m.get_children():
			if c is PauseMenu:
				c.queue_free()
		m.queue_free()
		await frames(8)
		# --- hub: interact pill + board
		var hub := (load("res://levels/hub/hub.tscn") as PackedScene).instantiate()
		add_child(hub)
		await frames(30)
		var hp: Player = hub.get_node("Player")
		hp.global_position = Vector3(10.6, 0.05, 0.0)
		hp.velocity = Vector3.ZERO
		hp.snap_face(Vector3(1, 0, 0))
		await frames(40)
		await snap("hub_interact_" + tag)
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = true
		hub._unhandled_input(ev)
		await frames(30)
		await snap("hub_board_" + tag)
		hub.queue_free()
		get_tree().paused = false
		await frames(8)
	print("CAPTURE DONE")
	get_tree().quit()
