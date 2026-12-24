extends Node
## Every screen of the game's UI, one picture each. SHOT_OUT = folder; SHOT_TOUCH=1 = as on a phone.
var out := OS.get_environment("SHOT_OUT")
var world: Node

func snap(n: String) -> void:
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.92)

func open(path: String) -> void:
	get_tree().paused = false
	if world != null:
		world.queue_free()
		await get_tree().process_frame
	world = (load(path) as PackedScene).instantiate()
	add_child(world)
	for i in 25:
		await get_tree().process_frame

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.persist = false
	if OS.get_environment("SHOT_TOUCH") != "":
		(load("res://ui/touch/touch_controls.gd") as GDScript).force = true
	for id in ["1", "2", "3", "6"]:
		Save.model.record_clear(id, {"1": "S", "2": "B", "3": "SSS", "6": "A"}[id], 233.0)
	for f in ["opening", "hub_first_visit", "hub_after_first", "overtime_seen", "arrived_tide", "arrived_row"]:
		Save.model.mark_talked(f)
	Save.model.chips = 640
	Save.model.levels["vitality"] = 2
	Save.model.moves["gauntlets"] = true
	await open("res://ui/title/title.tscn")
	await get_tree().create_timer(0.6).timeout
	await snap("01_title")
	var ip := InfoPanel.open(world, "Start again from the beginning?\n\nYour old game will be replaced.", "Yes, start again")
	await get_tree().create_timer(0.4).timeout
	await snap("02_question")
	ip.close()
	await open("res://levels/hub/hub.tscn")
	world.hub_ui.say_now([["MARA", "Two days! He copied my voice and you did everything it said! It called you \"Debtor\", Dex!"]])
	await get_tree().create_timer(2.6).timeout
	await snap("03_town")
	world.hub_ui._lines.clear()
	for s in [["04_board", func() -> Node: return MissionBoard.open(world, "market")], ["05_shop", func() -> Node: return Shop.open(world, "pawn")],
			["06_stall", func() -> Node: return Shop.open(world, "gunsmith")], ["07_travel", func() -> Node: return TravelPanel.open(world, "market")]]:
		var p: Node = s[1].call()
		await get_tree().create_timer(0.6).timeout
		await snap(s[0])
		if s[0] == "05_shop":
			p.purchase("credit")
			await get_tree().create_timer(0.35).timeout
			await snap("19_sold")
		p.close()
		await get_tree().process_frame
	world._play_title_card("ACT TWO: LOW TIDE\nDEAD FREIGHT", "res://levels/missions/mission_06.tscn")
	await get_tree().create_timer(0.95).timeout
	await snap("08_title_card")
	world.set_process(false)
	await open("res://levels/missions/mission_01.tscn")
	var hud := world.get_node("Hud") as Hud
	TimeDebt.seconds = 6.4
	StyleMeter.points = 1180.0
	StyleMeter._update_rank()
	hud.debug_stress()
	hud.set_objective("Clear the yard and free the crew")
	hud.hide_banner_now()
	hud.show_banner("BLOCK CLEAR - MOVE", 3.0)
	hud._line_t = 4.0
	await get_tree().create_timer(0.7).timeout
	await snap("09_fight")
	hud.hide_banner_now()
	hud.set_timer(-1.0)
	TimeDebt.seconds = 0.0
	TimeDebt.debt = 6.3
	hud._lines.clear()
	var boss := (load("res://enemies/collector/collector.tscn") as PackedScene).instantiate() as Collector
	world.add_child(boss)
	boss.global_position = world.get_node("Player").global_position + Vector3(0, 0, -4)
	hud.boss_name.text = "THE COLLECTOR"
	hud.set_boss(boss)
	boss.health.damage(300.0)
	boss.stagger = 60.0
	world.get_node("Player").health.damage(62.0)
	await get_tree().create_timer(0.6).timeout
	await snap("10_boss_debt")
	hud.set_boss(null)
	boss.queue_free()
	hud.show_clear("JOB DONE        PAID IN FULL\n\nTime taken      4:33\nBest tempo      RACING\nDamage taken    189\nFalls           0\nDebt left       0.5 s\nBorrowed        12.4 s\nChips            646  (interest -72)\nSaved total      1286")
	hud.add_clear_button("Return to The Night Market", func() -> void: pass)
	await get_tree().create_timer(2.0).timeout
	await snap("11_rank")
	hud.hide_clear()
	var pm := PauseMenu.open(world)
	await get_tree().create_timer(0.4).timeout
	await snap("12_pause")
	pm._open_touch_page()
	await snap("13_touch_page")
	pm.close()
	var ec := EndingChoice.open(world, load("res://data/story/mission_05_story.tres"), true)
	await get_tree().create_timer(0.4).timeout
	await snap("14_ending")
	ec._pick("pay")
	var mem := (load("res://ui/memory/memory_m2.tscn") as PackedScene).instantiate() as MemoryPlayer
	mem.captions = [["THE GIRL", "You are late again. You are always late."]]
	world.add_child(mem)
	mem.t = 9.0
	await snap("15_memory")
	mem.queue_free()
	var w := Wipe.new()
	add_child(w)
	w.mat.set_shader_parameter("aspect", 1.78)
	w._set_k(0.38)
	await snap("17_wipe")
	w.queue_free()
	TimeDebt.debt = 0.0
	TimeDebt.seconds = 7.0
	TimeDebt.overclock = true
	StyleMeter.points = 300.0
	StyleMeter._update_rank()
	await get_tree().create_timer(0.35).timeout
	hud.set_process(false)
	TimeDebt.overclock = true
	hud.fx.step(1.0, null)
	await snap("18_borrow")
	TimeDebt.overclock = false
	hud.set_process(true)
	var cr := Credits.open(world)
	cr.t = 9.0
	await snap("16_credits")
	get_tree().quit()
