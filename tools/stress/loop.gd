extends Node
## Stress P4.1: hub -> shop -> board -> Mission 1 -> rank screen -> hub, 10 times. Fails if memory, node count
## or orphan nodes keep growing after the caches are warm (compares loop 10 with loop 3).
## Run: godot --headless --fixed-fps 60 res://tools/stress/loop.tscn
const HUB := "res://levels/hub/hub.tscn"
const MISSION := "res://levels/missions/mission_01.tscn"
const LOOPS := 10
var stats: Array = []
var fails := 0

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func in_scene(path: String) -> bool:
	var s := get_tree().current_scene
	for i in 2400:         # the first clear plays a memory scene on the way home
		s = get_tree().current_scene
		if s != null and s.scene_file_path == path:
			await frames(5)
			return true
		await get_tree().process_frame
	return false

func check(c: bool, what: String) -> void:
	if not c:
		fails += 1
		print("  FAIL ", what)

func find(parent: Node, type: Variant) -> Node:
	for c in parent.get_children():
		if is_instance_of(c, type):
			return c
	return null

func _ready() -> void:
	await frames(2)
	Save.reset()
	get_tree().current_scene = null
	get_tree().change_scene_to_file(HUB)
	for loop in LOOPS:
		check(await in_scene(HUB), "loop %d: hub loaded" % loop)
		var hub := get_tree().current_scene
		var player: Player = hub.get_node("Player")
		await frames(240)   # let banners, the gate beat and one-shot effects finish
		hub._open_shop()
		await frames(5)
		var shop := find(hub, Shop) as Shop
		check(shop != null, "loop %d: shop opens" % loop)
		if shop != null:
			shop.close()
		await frames(5)
		hub._open_board()
		await frames(5)
		var board := find(hub, MissionBoard) as MissionBoard
		check(board != null, "loop %d: board opens" % loop)
		if board != null:
			board.cards[0].pressed.emit()
			board.head_btn.pressed.emit()
		await frames(5)
		check(not get_tree().paused, "loop %d: world runs after the board" % loop)
		player.global_position = Vector3(0, 0.05, 22.5)
		check(await in_scene(MISSION), "loop %d: mission loaded" % loop)
		var mc: MissionController = get_tree().current_scene.get_node("MissionController")
		var hud: Hud = get_tree().current_scene.get_node("Hud")
		await frames(120)
		mc.state = &"final_clear"
		await frames(6)
		mc._on_end_entered(mc.player)
		await frames(30)
		check(hud.clear_button != null, "loop %d: rank screen" % loop)
		hud.clear_button.pressed.emit()
		check(await in_scene(HUB), "loop %d: back in the hub" % loop)
		await frames(240)
		var s := {"mem": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
			"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT))}
		stats.append(s)
		print("LOOP %d mem=%.1fMB nodes=%d orphans=%d objects=%d" % [loop + 1, s.mem, s.nodes, s.orphans, s.objects])
		if loop < LOOPS - 1:
			get_tree().change_scene_to_file("res://levels/hub/hub.tscn")
	var a: Dictionary = stats[2]
	var b: Dictionary = stats[LOOPS - 1]
	check(b.nodes - a.nodes <= 10, "node count grew %d" % (b.nodes - a.nodes))
	check(b.orphans - a.orphans <= 0, "orphan nodes grew %d" % (b.orphans - a.orphans))
	check(b.mem - a.mem <= 5.0, "memory grew %.1f MB" % (b.mem - a.mem))
	check(b.objects - a.objects <= 100, "objects grew %d" % (b.objects - a.objects))
	Save.reset()
	print("STRESS LOOP ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
