extends Node
## S10: is the launched enemy on screen through a juggle (camera with and without juggle framing), and does an
## off-screen wind-up get an arrow. Run: godot --headless --fixed-fps 60 res://tests/sim/sim_s10_frame.tscn
var fails := 0

func check(ok: bool, msg: String) -> void:
	if ok:
		print("  ok   ", msg)
	else:
		fails += 1
		print("  FAIL ", msg)

func step(n: int = 1) -> void:
	for i in n:
		await get_tree().process_frame

## Launch -> follow -> two air hits -> slam against one Clocker with `wall` m of street in front. Counts frames.
func juggle(framing: bool, side: float, yaw_off: float) -> Dictionary:
	var arena := (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(arena)
	await step(8)
	var player := arena.get_node("Player") as Player
	var rig := arena.get_node("CameraRig") as CameraRig
	rig.frame_juggle = framing
	player.input.simulated = true
	player.global_position = (arena.get_node("NavRegion/Level/arena_01_zone") as Node3D).global_position * Vector3(1, 0, 1) + Vector3(side, 0.05, 0)
	for i in 400:
		if get_tree().get_first_node_in_group("clockers") != null:
			break
		await step()
	await step(40)
	var foes := get_tree().get_nodes_in_group("clockers")
	var e := foes[0] as Clocker
	for other in foes:
		if other != e:
			other.queue_free()
	await step(2)
	e.warp_left = 0.0
	e.attack_cooldown = 99.0
	e.health.max_health = 400.0
	e.health.heal_full()
	var fwd := Vector3(0, 0, -1)
	e.global_position = player.global_position + fwd * 2.0
	player.snap_face(fwd)
	rig.yaw = yaw_off
	await step(30)
	var out := {"frames": 0, "off": 0, "edge": 0}
	player.special_down()
	var taps := {20: &"a", 36: &"a", 52: &"s"}
	var air := 0
	for i in 240:
		await step()
		if not player.is_on_floor():
			air += 1
			if taps.has(air):
				if taps[air] == &"s":
					player.special_up()
					player.special_down()
				else:
					player.input.tap(&"attack")
		if air > 0 and not e.is_on_floor():
			var cam := rig.cam
			var view := get_viewport().get_visible_rect().size
			out["frames"] += 1
			for h in [0.3, 1.6]:
				var at := e.global_position + Vector3(0, h, 0)
				var p := cam.unproject_position(at)
				if cam.is_position_behind(at) or not Rect2(Vector2.ZERO, view).has_point(p):
					out["off"] += 1
					break
				if not Rect2(view * 0.08, view * 0.84).has_point(p):
					out["edge"] += 1
					break
	player.special_up()
	arena.queue_free()
	await step(4)
	return out

func _ready() -> void:
	Save.persist = false
	Save.reset()
	get_window().size = Vector2i(852, 393)   # phone shape (headless starts square)
	await step(2)
	print("  view=", get_viewport().get_visible_rect().size)
	var total := {false: [0, 0, 0], true: [0, 0, 0]}
	for framing in [false, true]:
		for case in [[0.0, 0.0], [2.5, 0.0], [-2.5, 0.0], [0.0, 0.7], [0.0, -0.7]]:
			var r: Dictionary = await juggle(framing, case[0], case[1])
			print("  framing=%s side=%.1f yaw=%.1f airborne_frames=%d offscreen=%d near_edge=%d" % [framing, case[0], case[1], r["frames"], r["off"], r["edge"]])
			total[framing][0] += r["frames"]
			total[framing][1] += r["off"]
			total[framing][2] += r["edge"]
	print("CAMERA old: airborne=%d offscreen=%d near_edge=%d" % total[false])
	print("CAMERA new: airborne=%d offscreen=%d near_edge=%d" % total[true])
	check(total[true][0] > 100, "the juggle happened in every run")

	print("off-screen wind-up arrow")
	var arena := (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(arena)
	await step(8)
	var player := arena.get_node("Player") as Player
	player.global_position = (arena.get_node("NavRegion/Level/arena_01_zone") as Node3D).global_position * Vector3(1, 0, 1) + Vector3(0, 0.05, 0)
	for i in 400:
		if get_tree().get_first_node_in_group("clockers") != null:
			break
		await step()
	await step(40)
	var e := get_tree().get_first_node_in_group("clockers") as Clocker
	var marks: ThreatMarks
	for c in arena.get_node("Hud").get_children():
		if c is ThreatMarks:
			marks = c
	check(marks != null, "the mission adds the threat marks")
	e.warp_left = 0.0
	var cam := get_viewport().get_camera_3d()
	var back := cam.global_basis.z * Vector3(1, 0, 1)
	e.global_position = player.global_position + back.normalized() * 7.0
	e.change_state(&"windup", {"move": e.data.swipe})
	await step(2)
	check(marks.marks.size() == 1 and (marks.marks[0][0] as Vector2).y > marks.size.y * 0.5, "behind the camera: one arrow, low on screen")
	e.change_state(&"idle")
	e.attack_cooldown = 99.0
	e.global_position = player.global_position - back.normalized() * 2.0
	e.change_state(&"windup", {"move": e.data.swipe})
	await step(2)
	check(marks.marks.is_empty(), "in view: no arrow")
	print("SIM ", "PASS S10 frame" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails else 0)
