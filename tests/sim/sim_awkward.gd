extends Node
## Stress P4.3: pause, focus loss and death during a dodge, a borrow, a heal, the Collector's entrance and the
## rank screen. After each the game must not be locked: tree running, player moves, nothing held or stuck on.
## Run: godot --headless --fixed-fps 60 res://tests/sim/sim_awkward.tscn
var fails := 0
var m: Node
var mc: MissionController
var player: Player

func check(c: bool, what: String) -> void:
	if not c:
		fails += 1
		print("  FAIL ", what)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func pause_menu() -> PauseMenu:
	for c in mc.get_children():
		if c is PauseMenu and not c.is_queued_for_deletion():
			return c
	return null

func press_pause() -> void:
	var ev := InputEventAction.new()
	ev.action = "pause"
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	await get_tree().process_frame
	ev = InputEventAction.new()
	ev.action = "pause"
	Input.parse_input_event(ev)
	await get_tree().process_frame

## Start an action, returning once the player is really in it.
func begin(what: String) -> void:
	await settle()
	player.velocity = Vector3.ZERO
	TimeDebt.seconds = TimeDebt.max_seconds
	TimeDebt.debt = 0.0
	match what:
		"dodge":
			player.input.tap(&"dodge")
			await frames(4)
			check(player.state_name == &"dodge", "setup: dodging (%s)" % player.state_name)
		"borrow":
			player.input.press(&"borrow")
			await frames(4)
			check(TimeDebt.overclock, "setup: borrowing")
		"heal":
			player.health.current = 40.0
			player.input.press(&"heal")
			await frames(10)
			check(player.heal_t > 0.0, "setup: healing")

func release() -> void:
	for a: StringName in [&"borrow", &"heal", &"dodge", &"attack", &"gun"]:
		player.input.release(a)
	player.input.sim_move = Vector2.ZERO

func settle() -> void:
	release()
	for i in 300:
		if player.state_name in [&"idle", &"run"]:
			break
		await get_tree().physics_frame
	await frames(3)

func alive_and_free(tag: String) -> void:
	await settle()
	check(not get_tree().paused, tag + ": tree not paused")
	check(player.state_name in [&"idle", &"run"], "%s: back to idle/run (%s)" % [tag, player.state_name])
	check(not TimeDebt.overclock, tag + ": not stuck borrowing")
	check(player.heal_t < 0.0, tag + ": not stuck healing")
	var from := player.global_position
	player.input.sim_move = Vector2(0, -1)
	await frames(20)
	var went := player.global_position.distance_to(from)
	if went < 0.3:   # a wall ahead: try the other way
		player.input.sim_move = Vector2(0, 1)
		await frames(20)
		went = player.global_position.distance_to(from)
	player.input.sim_move = Vector2.ZERO
	check(went > 0.3, "%s: player can move (%.2f m)" % [tag, went])

func focus_loss() -> void:
	get_tree().root.propagate_notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames(3)
	get_tree().root.propagate_notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)

func kill() -> void:
	player.health.damage(9999.0)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	m = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	m.process_mode = Node.PROCESS_MODE_PAUSABLE   # as in the real game: the pause menu stops the mission
	add_child(m)
	mc = m.get_node("MissionController")
	player = m.get_node("Player")
	player.input.simulated = true
	await frames(30)
	for what: String in ["dodge", "borrow", "heal"]:
		await begin(what)
		await press_pause()
		check(get_tree().paused and pause_menu() != null, what + ": pause menu opens")
		for i in 60:
			await get_tree().process_frame
		release()   # finger lifted while paused
		await press_pause()
		check(pause_menu() == null, what + ": pause menu closes")
		await alive_and_free("pause during " + what)
		await begin(what)
		await focus_loss()
		release()
		await alive_and_free("focus loss during " + what)
		await begin(what)
		kill()
		check(player.state_name == &"dead", what + ": dies")
		await frames(10)
		await press_pause()   # pause while dead
		await press_pause()
		await frames(150)
		check(player.health.current > 0.0, what + ": respawned")
		await alive_and_free("death during " + what)
	# --- the Collector's entrance
	mc.story.start_boss()
	await frames(20)
	await press_pause()
	for i in 90:
		await get_tree().process_frame
	await press_pause()
	check(is_instance_valid(mc.story.boss), "boss entrance: boss there after the pause")
	await focus_loss()
	kill()
	await frames(200)
	check(player.health.current > 0.0 and mc.story.boss_active, "boss entrance: death restarts the boss fight")
	var bosses := get_tree().get_nodes_in_group("clockers").filter(func(c: Node) -> bool: return c is Collector and not c.is_queued_for_deletion())
	check(bosses.size() == 1, "boss entrance: exactly one Collector (%d)" % bosses.size())
	await alive_and_free("death during boss entrance")
	# --- the rank screen
	mc.story.boss.queue_free()
	mc.story.boss_active = false
	mc.state = &"final_clear"
	await frames(6)
	mc._on_end_entered(player)
	await frames(10)
	var hud: Hud = m.get_node("Hud")
	check(mc.state == &"done" and hud.clear_panel.visible, "rank screen shows")
	await press_pause()
	check(pause_menu() == null and not get_tree().paused, "rank screen: pause does not open over it")
	await focus_loss()
	kill()
	await frames(200)
	check(hud.clear_panel.visible and hud.clear_button != null and not hud.clear_button.disabled and not get_tree().paused,
		"rank screen: still usable after focus loss and a late death")
	Save.reset()
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
