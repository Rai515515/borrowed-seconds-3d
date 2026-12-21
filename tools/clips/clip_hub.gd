extends Node
## H18 Movie Maker clips for the hub (never touches the real save).
## CLIP=loop: 60 s — hub arrival -> board -> Mission 1 chosen -> walk out -> FIRST LOAN -> arena 1 fight.
## CLIP=return: 20 s — Mission 1 rank screen -> Return to the Night Market -> hub (Overtime opens) -> shop.
## Run: CLIP=loop godot --path . res://tools/clips/clip_hub.tscn --write-movie build/clips/hub_loop_60s.avi --fixed-fps 30
const FPS := 30.0
var clip := "loop"
var frames_done := 0
var hub: Node
var player: Player
var mission: Node
var mc: MissionController

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # keep counting frames while the shop pauses the tree
	Save.persist = false
	Save.reset()
	TimeDebt.reset_run(10.0, 10.0)
	clip = OS.get_environment("CLIP") if OS.get_environment("CLIP") != "" else "loop"
	get_tree().current_scene = null
	await run()
	get_tree().quit()

func _process(_d: float) -> void:
	frames_done += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func secs(s: float) -> void:
	await frames(int(round(s * FPS)))

func pad_to(total: int) -> void:
	while frames_done < total:
		await get_tree().process_frame

func wait_scene(path: String, max_frames: int = 600) -> Node:
	for i in max_frames:
		await get_tree().process_frame
		var cs := get_tree().current_scene
		if cs != null and cs.scene_file_path == path:
			return cs
	return get_tree().current_scene

func interact(h: Node) -> void:
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	h._unhandled_input(ev)

## Walk in a straight line toward target using simulated stick input (camera-relative).
func walk_to(target: Vector3, stop: float = 0.3, max_s: float = 9.0) -> void:
	for i in int(max_s * FPS):
		if player == null or not is_instance_valid(player):
			break
		var d := target - player.global_position
		d.y = 0
		if d.length() <= stop:
			break
		var w := d.normalized()
		var v := w.rotated(Vector3.UP, -player.camera_yaw())
		player.input.sim_move = Vector2(v.x, v.z)
		await get_tree().process_frame
	if player != null and is_instance_valid(player):
		player.input.sim_move = Vector2.ZERO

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

func nearest_enemy() -> Node3D:
	var best: Node3D
	for n in get_tree().get_nodes_in_group("targetable"):
		var t := n as Node3D
		if t == null:
			continue
		if best == null or t.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position):
			best = t
	return best

func run() -> void:
	if clip == "return":
		await run_return()
	else:
		await run_loop()

func run_loop() -> void:
	get_tree().change_scene_to_file("res://levels/hub/hub.tscn")
	hub = await wait_scene("res://levels/hub/hub.tscn")
	player = hub.get_node("Player") as Player
	player.input.simulated = true
	await secs(7.5)                        # arrival, Mara subtitle
	await walk_to(Vector3(10.6, 0, 0.0))   # to the board
	await secs(0.6)
	interact(hub)
	await secs(1.2)
	var board := find_board()
	if board != null:
		board.cards[0].pressed.emit()
		await secs(1.3)
		board.head_btn.pressed.emit()
	await secs(1.0)
	await walk_to(Vector3(10.0, 0, 2.5), 0.4, 3.0)
	await walk_to(Vector3(4.0, 0, 8.5), 0.4, 3.0)
	await walk_to(Vector3(0.0, 0, 12.0), 0.4, 3.0)
	await walk_to(Vector3(0.0, 0, 22.0), 0.4, 5.0)
	mission = await wait_scene("res://levels/missions/mission_01.tscn", 400)
	await secs(1.0)
	mc = mission.get_node("MissionController") as MissionController
	player = mission.get_node("Player") as Player
	player.input.simulated = true
	await walk_to(mc.level.get_node("arena_01_zone").global_position + Vector3(0, 0, 4.0), 0.6, 10.0)
	# fight in Arena 1 until the clip is full
	while frames_done < 1800:
		if mc != null and player != null and is_instance_valid(player):
			if mc.spawner.alive.size() > 0:
				var e := nearest_enemy()
				if e != null:
					var d := e.global_position - player.global_position
					d.y = 0
					if d.length() > 2.0:
						var w := d.normalized()
						var v := w.rotated(Vector3.UP, -player.camera_yaw())
						player.input.sim_move = Vector2(v.x, v.z)
					else:
						player.input.sim_move = Vector2.ZERO
			player.input.tap(&"attack")
		await get_tree().process_frame
	await pad_to(1800)

func run_return() -> void:
	get_tree().change_scene_to_file("res://levels/missions/mission_01.tscn")
	mission = await wait_scene("res://levels/missions/mission_01.tscn")
	await secs(1.2)
	mc = mission.get_node("MissionController") as MissionController
	player = mission.get_node("Player") as Player
	player.input.simulated = true
	mc.state = &"final_clear"
	await frames(6)
	mc._on_end_entered(player)
	await secs(6.5)                        # rank screen
	var hud := mission.get_node("Hud") as Hud
	if hud.clear_button != null:
		hud.clear_button.pressed.emit()
	hub = await wait_scene("res://levels/hub/hub.tscn")
	player = hub.get_node("Player") as Player
	player.input.simulated = true
	await secs(3.2)                        # arrival + Overtime rise beat
	await walk_to(Vector3(3.6, 0, 6.0), 0.4, 3.0)   # around the clock tower
	await walk_to(Vector3(4.2, 0, -8.0), 0.4, 3.0)
	await walk_to(Vector3(0.0, 0, -14.2), 0.35, 3.0)
	await secs(0.5)
	interact(hub)
	await secs(3.0)                        # shop open
	await pad_to(600)
