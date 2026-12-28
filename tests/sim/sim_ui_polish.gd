extends Node
## Verify the visual-system helpers, status language, row fit and title
## controls using the actual game screens rather than a mockup.
var failures: Array[String] = []

func check(ok: bool, msg: String) -> void:
	if not ok:
		failures.append(msg)
		print("SIM FAIL: ", msg)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	Save.persist = false
	Save.reset()
	for width in [80.0, 140.0, 240.0, 380.0]:
		for pair in [[Ui.TITLE, "FORECLOSURE / CLOCK TOWER", 22], [Ui.TEXT, "The Regent freezes time around the player", 16]]:
			var fitted := Ui.fit_line(pair[0], pair[1], width, pair[2], 14)
			check(pair[0].get_string_size(fitted[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fitted[1]).x <= width + 0.1, "line fits %.0f px" % width)
			check(fitted[1] >= 14, "minimum readable text size")
	var title := (load("res://ui/title/title.tscn") as PackedScene).instantiate()
	add_child(title)
	await frames(20)
	var viewport := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	for b in title.menu.get_children():
		if b is Button:
			check(viewport.encloses(b.get_global_rect()), "title button fits: " + b.title)
	check(title.first != null and title.first.has_focus(), "title first control focused")
	title.queue_free()
	await frames(3)
	var shop := Shop.open(self)
	await frames(8)
	check(shop.tab_buttons[0].button_pressed, "selected shop tab highlighted")
	shop.show_tab(1)
	await frames(3)
	check(shop.tab_buttons[1].button_pressed and not shop.tab_buttons[0].button_pressed, "active tab follows selection")
	for r in shop.list.get_children():
		check(r.tooltip_text.contains(r.title), "complete title accessible on the row")
	shop.close()
	await frames(3)
	var hud := (load("res://ui/hud/hud.tscn") as PackedScene).instantiate() as Hud
	add_child(hud)
	await frames(3)
	TimeDebt.reset_run()
	hud._update_time(0.0)
	check(hud.sec_label.text.contains("SECONDS"), "reserve is named")
	TimeDebt.set_glitch_zone(Vector3.ZERO, 6.0)
	TimeDebt.debt = TimeDebt.PURPLE_AT
	hud._update_time(0.0)
	check(hud.sec_label.text.contains("GLITCH"), "local glitch is explained on the HUD")
	check(hud.sec_label.get_theme_color("font_color") == Ui.GLITCH, "glitch has its distinct accent")
	TimeDebt.clear_glitch_zone()
	hud._update_time(0.0)
	check(not hud.sec_label.text.contains("GLITCH"), "no false glitch indicator outside the arena")
	TimeDebt.reset_run()
	hud.queue_free()
	await frames(2)
	print("SIM PASS UI polish" if failures.is_empty() else "SIM FAIL UI polish")
	get_tree().quit(0 if failures.is_empty() else 1)
