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
	# Both newly bundled fonts must load and fit critical display strings.
	check(Ui.TITLE.get_font_name().contains("Oxanium"), "display font is Oxanium")
	check(Ui.TEXT.get_font_name().contains("Space Grotesk"), "text font is Space Grotesk")
	check(ThemeDB.get_project_theme().default_font == Ui.TEXT, "all ordinary controls share new text font")
	for dimensions in [Vector2(12, 6), Vector2(96, 22), Vector2(240, 48), Vector2(680, 520)]:
		var rect := Rect2(Vector2.ZERO, dimensions)
		for kind in [TicketBox.Kind.TICKET, TicketBox.Kind.RECEIPT, TicketBox.Kind.SLANT]:
			var style := TicketBox.make(kind, Ui.INK, Ui.BRASS)
			var contour := style._outline(rect)
			check(contour.size() > 4, "rounded silhouette")
			check(Geometry2D.triangulate_polygon(contour).size() > 0, "rounded silhouette triangulates")
			for pt in contour:
				check(pt.x >= -0.01 and pt.x <= dimensions.x + 0.01 and pt.y >= -0.01 and pt.y <= dimensions.y + 0.01, "rounded points stay inside control")
	var title := (load("res://ui/title/title.tscn") as PackedScene).instantiate()
	add_child(title)
	await frames(1)
	for row in title.menu.get_children():
		if row is TicketRow:
			check(is_equal_approx(row.self_modulate.a, 1.0), "visible title navigation from first frame")
	await frames(19)
	var viewport := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	for b in title.menu.get_children():
		if b is Button:
			check(viewport.encloses(b.get_global_rect()), "title button fits: " + b.title)
	check(title.first != null and title.first.has_focus(), "title first control focused")
	# Help must describe the actual v7 controls, not the old pistol or unsupported
	# attack swipe. Exercise the real information panel for both input layouts.
	var tc: GDScript = load("res://ui/touch/touch_controls.gd")
	for touch in [false, true]:
		tc.force = touch
		title._controls()
		await frames(4)
		var help: InfoPanel = null
		for child in title.get_children():
			if child is InfoPanel:
				help = child
		check(help != null, "title controls opens real panel")
		if help != null:
			check(help.label.text.contains("Tick") and help.label.text.contains("special") and help.label.text.to_lower().contains("aim assist"), "current combat and aiming explained")
			check(not help.label.text.to_lower().contains("pistol") and not help.label.text.to_lower().contains("swipe"), "no stale or unsupported input instructions")
			check(viewport.encloses(help.panel.get_global_rect()), "controls panel fits the game viewport")
			help.close()
			await frames(3)
	tc.force = false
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
