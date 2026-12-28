extends Node
## Conversations as a player meets them (not the fast path other tests use): tap finishes the line, tap again goes on, SKIP keeps the
## cues, the camera, the HUD and the pause state come back.
var fails: Array[String] = []

func check(ok: bool, what: String) -> void:
	if not ok:
		fails.append(what)
		print("  FAIL ", what)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func tap(t: TalkScene, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = Vector2(200, 300)
	e.pressed = down
	t._input(e)

func _ready() -> void:
	Save.persist = false
	Save.reset()
	for f in ["opening", "hub_first_visit"]:
		Save.model.mark_talked(f)
	TalkScene.fast = false
	var hub := (load("res://levels/hub/hub.tscn") as PackedScene).instantiate()
	add_child(hub)
	await frames(12)
	var p := hub.get_node("Player") as Player
	var cam := get_viewport().get_camera_3d()
	var seen: Array = []
	var ended := [0]
	var t := TalkScene.play(hub, [["ITO", "One."], ["@", "bang"], ["DEXTER", "Two, and a little longer than that."], ["", "Three."], ["@", "hold 0.2"], ["MARA", "Four."]],
		{"ITO": hub.ito, "DEXTER": p}, [[p, hub.ito.global_position + Vector3(0, 0, 2.5), hub.ito.global_position]], func(w: String) -> void: seen.append(w))
	t.finished.connect(func() -> void: ended[0] += 1)
	await frames(2)
	check(get_tree().paused and t._cam.current and t.index == 0, "it opens, the game holds still, its camera is on")
	check(not (hub.hub_ui as CanvasLayer).visible, "the town's own words are hidden")
	tap(t, true)
	await frames(1)
	check(t.index == 0, "nothing happens on the press")
	tap(t, false)
	check(t.index == 0 and t._typed >= 4, "first tap: the whole line")
	tap(t, true)
	tap(t, false)
	check(t.index == 2 and seen == ["bang"], "second tap: next line, the cue on the way is played (%d %s)" % [t.index, seen])
	check(t._cam.global_position.distance_to(TalkScene.head_of(p)) < 3.0, "the camera is on whoever talks")
	for i in 2:
		tap(t, true)
		tap(t, false)
	for i in 2:
		tap(t, true)
		tap(t, false)
	check(t._hold > 0.0, "a pause without words")
	await get_tree().create_timer(0.35).timeout
	check(t.index == 5, "and it goes on by itself (%d)" % t.index)
	for i in 2:
		tap(t, true)
		tap(t, false)
	await frames(2)
	check(ended[0] == 1 and not is_instance_valid(t), "it ends once")
	check(not get_tree().paused and get_viewport().get_camera_3d() == cam and (hub.hub_ui as CanvasLayer).visible, "everything is as before")
	seen.clear()
	t = TalkScene.play(hub, [["ITO", "One."], ["@", "a"], ["ITO", "Two."], ["@", "b"]], {"ITO": hub.ito}, [], func(w: String) -> void: seen.append(w))
	await frames(2)
	t.skip()
	await frames(2)
	check(seen == ["a", "b"] and not get_tree().paused, "SKIP still plays what happens in the scene %s" % [seen])
	for id in Scenes.S:             # every scene of the story opens and closes
		var who := {"DEXTER": p, "ITO": hub.ito}
		t = TalkScene.play(hub, Scenes.of(id), who)
		await frames(1)
		var guard := 0
		while is_instance_valid(t) and not t.done and guard < 400:
			guard += 1
			t._hold = 0.0 if t._hold <= 0.0 else 0.001
			t._typed = 999.0
			t.advance()
			await frames(1)
		check(guard < 400 and not get_tree().paused, "scene %s plays through" % id)
	# The opening offer is a physical prop movement, not narrated text.
	t = TalkScene.play(hub, [["ITO", "Ready."], ["@", "offer_time"], ["@", "hold 2.4"], ["ITO", "Done."]], {"ITO":hub.ito,"DEXTER":p})
	await frames(2)
	t._offer_time()
	var bowl := t.get_node_or_null("OfferBowl") as Node3D
	check(is_instance_valid(bowl), "wake offer creates bowl prop")
	if is_instance_valid(bowl):
		var first := bowl.global_position
		await get_tree().create_timer(0.82).timeout
		check(bowl.global_position.distance_to(first) > 0.05, "bowl is physically brought down")
		check(t.get_node_or_null("OfferPulse") != null, "gift pulse travels during scene")
	t.skip()
	await frames(3)
	check(not get_tree().paused, "scene cleanup restores world")
	TalkScene.fast = true
	print("SIM PASS talk" if fails.is_empty() else "SIM FAIL talk: %s" % [fails])
	get_tree().quit(0 if fails.is_empty() else 1)
