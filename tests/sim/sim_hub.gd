extends Node
## H15 hub flow sim: hub -> board -> pick Mission 1 -> mission loads; force clear -> hub at
## spawn_player_from_mission; shop opens at the counter; Overtime gate closed before / open after
## the first clear; Mara line changes after the clear.
## Run: godot --headless --fixed-fps 60 res://tests/sim/sim_hub.tscn
var fails := 0
var hub: Node
var player: Player

func check(ok: bool, msg: String) -> void:
	if ok:
		print("  ok   ", msg)
	else:
		fails += 1
		print("  FAIL ", msg)

func frames(n: int = 1) -> void:
	for i in n:
		await get_tree().process_frame

func wait_until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await get_tree().process_frame
	return cond.call()

func at(p: Vector3, want: Vector3) -> bool:
	return Vector2(p.x - want.x, p.z - want.z).length() < 0.2

func queued(h: Node, text: String) -> bool:
	for l in h.hub_ui._lines:
		if String(l[1]) == text:
			return true
	return h.hub_ui.sub_text.text == text

func interact(h: Node) -> void:
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	h._unhandled_input(ev)

func go(h: Node, pos: Vector3, face: Vector3) -> void:
	player.global_position = pos
	player.snap_face(face)
	player.velocity = Vector3.ZERO

func load_scene(path: String) -> void:
	get_tree().change_scene_to_file(path)
	await wait_until(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == path, 120)

func _ready() -> void:
	TalkScene.fast = true      # said here, never left to the display: headless and graphical runs must match
	await run()
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)

func run() -> void:
	await frames(2)
	Save.reset()
	Save.model.mark_talked("opening")   # the opening cards have their own check at the end
	TimeDebt.reset_run(10.0, 10.0)
	TimeDebt.debt = 0.0
	var story: StoryData = load("res://data/story/hub_story.tres")
	# keep the test node alive across scene changes
	get_tree().current_scene = null
	await load_scene("res://levels/hub/hub.tscn")
	hub = get_tree().current_scene
	player = hub.get_node("Player")
	await frames(3)
	var before_line: String = story.lines["first_visit"][0][1]
	var after_line: String = story.lines["after_first"][0][1]
	check(GameState.state == &"hub", "game starts in the hub (state %s)" % GameState.state)
	check(at(player.global_position, Vector3(0, 0, 11)), "spawned at spawn_player (%s)" % player.global_position)
	check(hub.crowd.size() == 6 and hub.clerk != null and hub.ito != null, "hub NPCs present (crowd %d, clerk, ito)" % hub.crowd.size())
	check(hub.hub_ui.sub_panel.visible and hub.hub_ui.sub_text.text == before_line, "Mara first-visit line shows (%s)" % hub.hub_ui.sub_text.text)
	# ---- Overtime gate closed before the first clear ----
	check(absf(hub.gate.position.y) < 0.01 and hub.gate_body.collision_layer != 0, "Overtime gate closed and solid before the first clear")
	check(not hub._beating, "no Overtime camera beat before the first clear")
	# ---- walk to the board, interact, pick Mission 1 ----
	go(hub, Vector3(10.5, 0.05, 0), Vector3(1, 0, 0))
	await frames(6)
	check(hub.prompt.visible and hub.prompt.text == "E  /  Job Board", "board prompt shows at board_interact")
	interact(hub)
	await frames(4)
	var board: MissionBoard = null
	for c in hub.get_children():
		if c is MissionBoard:
			board = c
	check(board != null and get_tree().paused, "board opens and pauses the world")
	check(board.cards.size() == 7 and not board.cards[0].disabled and board.cards[4].disabled, "7 cards; Mission 1 playable, card 5 locked")
	board.cards[0].pressed.emit()
	await frames(2)
	check(board.selected == 1 and not board.head_btn.disabled, "Mission 1 chosen -> Head out enabled")
	var pos_before: Vector3 = player.global_position
	board.head_btn.pressed.emit()
	await frames(5)
	check(not get_tree().paused and hub.objective == "Go through the arch", "Head out sets objective and resumes the world")
	check(at(player.global_position, pos_before), "no teleport on Head out")
	check(hub.arrow.visible and hub.arrow.global_transform.basis.y.dot((Vector3(0, 0, 22.5) - player.global_position).normalized()) > 0.95, "floor arrow points at mission_01_entry")
	# ---- walk into mission_01_entry -> title card -> mission loads ----
	var card_seen := false
	player.global_position = Vector3(0, 0.05, 22.5)
	for i in 220:
		await get_tree().process_frame
		if get_tree().current_scene != null and get_tree().current_scene.scene_file_path == "res://levels/missions/mission_01.tscn":
			break
		for c in hub.get_children():
			if c is CanvasLayer and c.layer == 50:
				for l in c.find_children("*", "Label", true, false):
					if (l as Label).text.ends_with("FIRST LOAN"):
						card_seen = true
	check(card_seen, "FIRST LOAN title card shows")
	var mission: Node = get_tree().current_scene
	check(mission.scene_file_path == "res://levels/missions/mission_01.tscn", "mission_01 loads (%s)" % mission.scene_file_path)
	check(GameState.state == &"mission_1", "game state is mission_1")
	# ---- force a clear -> rank screen -> Return to the Night Market ----
	var mc: MissionController = mission.get_node("MissionController")
	var hud: Hud = mission.get_node("Hud")
	mc.state = &"final_clear"
	await frames(6)
	mc._on_end_entered(mc.player)
	await frames(6)
	check(hud.clear_panel.visible and hud.clear_button != null and hud.clear_button.text == "Return to The Night Market", "rank screen shows Return to the Night Market")
	check(Save.model.missions_cleared >= 1 and Save.model.best_rank_of("1") != "", "clear recorded in the save (clears %d, rank %s)" % [Save.model.missions_cleared, Save.model.best_rank_of("1")])
	hud.clear_button.pressed.emit()
	await frames(4)
	var mem: MemoryPlayer = null
	for c in mc.get_children():
		if c is MemoryPlayer:
			mem = c
	check(mem != null and get_tree().paused, "the Mission 1 memory plays once on the way out")
	mem.t = mem.duration_s - 0.1
	await wait_until(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == "res://levels/hub/hub.tscn", 120)
	hub = get_tree().current_scene
	await frames(4)
	player = hub.get_node("Player")
	check(hub.scene_file_path == "res://levels/hub/hub.tscn", "Return loads the hub")
	check(at(player.global_position, Vector3(0, 0, 12)), "back in the hub at spawn_player_from_mission (%s)" % player.global_position)
	# ---- Mara line changed after the clear ----
	check(after_line != before_line, "after-first-clear Mara line differs from the first-visit line")
	check(queued(hub, after_line), "Mara after-first-clear line shows (%s)" % after_line)
	# ---- Overtime gate opens after the first clear (rise beat once) ----
	var beat_started: bool = hub._beating or hub.has_node("BeatCam")
	check(beat_started, "Overtime camera beat starts after the first clear")
	await wait_until(func() -> bool: return not hub._beating, 300)
	check(absf(hub.gate.position.y - hub.GATE_RISE) < 0.05 and hub.gate_body.collision_layer == 0, "Overtime gate open and not solid after the first clear (y %.2f)" % hub.gate.position.y)
	check(Save.model.talked("overtime_seen"), "Overtime rise marked seen")
	# ---- shop opens at the counter ----
	go(hub, Vector3(0, 0.05, -14.0), Vector3(0, 0, -1))
	await frames(8)
	check(hub.prompt.visible and hub.prompt.text == "E  /  Pawn & Seconds", "shop prompt shows at shop_counter (%s)" % hub.prompt.text)
	interact(hub)
	await frames(4)
	var shop: Shop = null
	for c in hub.get_children():
		if c is Shop:
			shop = c
	check(shop != null and get_tree().paused, "shop opens at the counter and pauses the world")
	check(shop.tab_buttons.size() == 3 and shop.tab_buttons[0].text == "BODY" and shop.tab_buttons[1].text == "TRICKS" and shop.tab_buttons[2].text == "POCKETS", "shop has Body / Tricks / Pockets")
	shop.close()
	await frames(5)
	check(not get_tree().paused, "shop closes and the world resumes")
	# walking north into the shop front must stop at the counter, not fall through the floor
	player.input.simulated = true
	go(hub, Vector3(0, 0.05, -12.6), Vector3(0, 0, -1))
	player.input.sim_move = Vector2(0, -1)
	for i in 90:
		await get_tree().process_frame
	player.input.sim_move = Vector2.ZERO
	await frames(6)
	check(player.global_position.y > -0.5 and player.global_position.z > -14.6, "shop blocker stops the player at the counter (%s)" % player.global_position)
	check(hub.prompt.visible and hub.prompt.text == "E  /  Pawn & Seconds", "shop prompt still shows at the blocker")
	TimeDebt.reset_run(10.0, 10.0)
	# ---- opening cards on a brand-new save; hub after each ending ----
	Save.reset()
	await load_scene("res://levels/hub/hub.tscn")
	get_tree().paused = false
	get_tree().reload_current_scene()
	Save.reset()
	await frames(6)
	hub = get_tree().current_scene
	var cards: MemoryPlayer = null
	for c in hub.get_children():
		if c is MemoryPlayer:
			cards = c
	check(cards != null and cards.captions.size() == 6 and get_tree().paused, "the prologue plays on a new save")
	if cards != null:
		cards.t = cards.duration_s - 0.05
	await frames(10)
	check(not get_tree().paused and Save.model.talked("opening"), "and hand over to the hub")
	check(Save.model.talked("scene_wake"), "he wakes at the noodle stall")
	for e in ["restored"]:
		Save.model.ending = e
		get_tree().reload_current_scene()
		await frames(6)
		hub = get_tree().current_scene
		check(hub.mara == null, "after the ending the hologram is gone")
		check(queued(hub, story.lines["after_" + e][0][1]), "the market speaks about the ending")
	Save.reset()
