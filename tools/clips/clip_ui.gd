extends Node
## About 20 s of the UI in motion, for --write-movie. Talk, job board, title card, the clock-hand sweep, a fight, the receipt.
func secs(s: float) -> void:
	await get_tree().create_timer(s).timeout

func sweep(next: String, old: Node, covered: bool) -> Node:
	var w := Wipe.new()
	add_child(w)
	w.mat.set_shader_parameter("aspect", 1.78)
	w._set_k(1.0)
	if not covered:
		var a := create_tween()
		a.tween_method(w._set_k, 0.0, 1.0, Wipe.SHUT_S)
		await a.finished
	old.queue_free()
	await get_tree().process_frame
	var n := (load(next) as PackedScene).instantiate()
	add_child(n)
	await secs(0.3)
	w.mat.set_shader_parameter("open", 1.0)
	var b := create_tween()
	b.tween_method(w._set_k, 0.0, 1.0, Wipe.OPEN_S)
	b.finished.connect(w.queue_free)
	return n

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.persist = false
	for f in ["opening", "hub_first_visit", "hub_after_first", "overtime_seen"]:
		Save.model.mark_talked(f)
	Save.model.record_clear("1", "S", 233.0)
	Save.model.record_clear("2", "B", 311.0)
	Save.model.chips = 640
	var hub := (load("res://levels/hub/hub.tscn") as PackedScene).instantiate()
	add_child(hub)
	await secs(0.5)
	hub.hub_ui.say_now([["ITO", "Eat first. Then go and get yourself killed."]])
	await secs(2.3)
	hub.hub_ui._lines.clear()
	var b := MissionBoard.open(hub, "market")
	await secs(0.9)
	b.cards[0].grab_focus()
	await secs(1.0)
	b.cards[1].grab_focus()
	await secs(0.9)
	b.close()
	var s := Shop.open(hub, "pawn")
	await secs(0.7)
	s.purchase("edge")
	await secs(1.5)
	s.close()
	var cl := CanvasLayer.new()
	cl.layer = 50
	hub.add_child(cl)
	TitleCard.open(cl, "ACT ONE: FIRST LOAN\nREPOSSESSION", JobPhoto.texture("3"))
	await secs(2.0)
	var m: Node = await sweep("res://levels/missions/mission_01.tscn", hub, true)
	var hud := m.get_node("Hud") as Hud
	(m.get_node("MissionController") as Node).set_process(false)
	hud.hide_banner_now()
	hud._lines.clear()
	hud.show_banner("THEY FOUND YOU", 1.8)
	hud.set_wave_text("Round 1 of 3     4 left")
	for i in 7:
		StyleMeter.points = [60.0, 190.0, 360.0, 580.0, 860.0, 1200.0, 1500.0][i]
		StyleMeter._update_rank()
		await secs(0.5)
	hud.hide_banner_now()
	var p := m.get_node("Player") as Player
	TimeDebt.seconds = 0.0
	TimeDebt.debt = 5.5
	p.health.damage(55.0)
	StyleMeter.player_hit()
	hud.say([["MARA", "Dex, your wrist is red. Why is your wrist red?"]])
	await secs(2.8)
	TimeDebt.debt = 0.4
	hud._lines.clear()
	hud.show_clear("JOB DONE        PAID IN FULL\n\nTime taken      4:33\nBest tempo      TIMELESS\nDamage taken    55\nFalls           0\nDebt left       0.4 s\nBorrowed        5.5 s\nChips            646  (interest -72)\nSaved total      1286")
	hud.add_clear_button("Return to The Night Market", func() -> void: pass)
	await secs(3.0)
	get_tree().quit()
