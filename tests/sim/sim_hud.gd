extends Node
## H2 gate: HUD never overlaps. Stress-fills every HUD slot, then checks that no two visible HUD
## Control rects intersect, that one banner shows at a time (queue max 2), that pop text is capped
## at 3 alive and <= 40 px tall, and that subtitles/banners hide behind pause / shop / rank.
## Run: godot --headless --fixed-fps 60 res://tests/sim/sim_hud.tscn
var fails := 0

class FakeBoss extends Node3D:
	func stagger_ratio() -> float:
		return 0.4
	func is_alive() -> bool:
		return true

func check(ok: bool, msg: String) -> void:
	if ok:
		print("  ok   ", msg)
	else:
		fails += 1
		print("  FAIL ", msg)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

static func underlay(c: Node) -> bool:
	var n := c
	while n != null:
		if n.has_meta("hud_underlay"):
			return true
		n = n.get_parent()
	return false

func collect(node: Node, out: Array) -> void:
	for c in node.get_children():
		if c is Control:
			var ctl := c as Control
			if ctl.is_visible_in_tree() and not underlay(ctl):
				var cls := ctl.get_class()
				if cls != "VBoxContainer" and cls != "HBoxContainer":
					out.append(ctl)
		collect(c, out)

func overlap_pairs(hud: Node) -> Array:
	var list: Array = []
	collect(hud, list)
	var bad: Array = []
	for i in list.size():
		var a: Control = list[i]
		for j in range(i + 1, list.size()):
			var b: Control = list[j]
			if a.is_ancestor_of(b) or b.is_ancestor_of(a):
				continue
			var r := a.get_global_rect().intersection(b.get_global_rect())
			if r.get_area() > 0.5:
				var an: String = "%s/%s" % [a.get_parent().name, a.name] if str(a.name) != "" else a.get_class()
				var bn: String = "%s/%s" % [b.get_parent().name, b.name] if str(b.name) != "" else b.get_class()
				bad.append("%s x %s" % [an, bn])
	return bad

func visible_pops() -> Array:
	var out: Array = []
	for c in get_children():
		if c is Label3D and (c as Label3D).visible:
			out.append(c)
	return out

func _ready() -> void:
	var m: Node = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	await frames(20)
	var hud: Hud = m.get_node("Hud")
	var player: Player = m.get_node("Player")
	var cam := get_viewport().get_camera_3d()
	# --- top-left stack order: HP -> Seconds/Debt -> power-ups -> objective -> wave ---
	var box := hud.hp_label.get_parent()
	var order: Array = []
	for c in box.get_children():
		if c == hud.hp_label or c == hud.sec_label or c == hud.buffs or c == hud.objective or c == hud.wave_label:
			order.append(c)
	var want: Array = [hud.hp_label, hud.sec_label, hud.buffs, hud.objective, hud.wave_label]
	check(order == want, "top-left VBox order HP -> Seconds/Debt -> power-ups -> objective -> wave")
	# --- stress everything at once ---
	var boss := FakeBoss.new()
	var hc := HealthComponent.new()
	hc.name = "Health"
	hc.max_health = 100.0
	hc.current = 70.0
	boss.add_child(hc)
	add_child(boss)
	hud.set_boss(boss)
	hud.debug_stress()
	await frames(4)
	check(hud.banner.visible and hud.banner.text == "STRESS BANNER ONE", "first banner shows")
	check(hud._banner_queue.size() == 2, "banner queue holds at most 2 waiting (got %d)" % hud._banner_queue.size())
	check(hud.sub_panel.visible, "subtitle panel shows while stress lines run")
	check(hud.clear_panel.visible == false, "rank panel hidden during play")
	var bad := overlap_pairs(hud)
	if bad.is_empty():
		print("HUD OVERLAP none")
	else:
		print("HUD OVERLAP ", bad)
	check(bad.is_empty(), "no two visible HUD Control rects intersect (%d pairs)" % bad.size())
	# --- banner one at a time ---
	hud.hide_banner_now()
	hud.show_banner("A", 0.1)
	hud.show_banner("B", 2.0)
	await frames(12)
	check(hud.banner.text == "B" and hud.banner.visible, "next banner starts after the first ends")
	hud.hide_banner_now()
	hud.show_banner("A", 2.0)
	await frames(2)
	# --- rank screen hides subtitles + banner ---
	hud.show_clear("MISSION CLEAR        RANK S\\n\\nR  restart")
	await frames(2)
	check(not hud.sub_panel.visible, "subtitle hidden under rank screen")
	check(not hud.banner.visible, "banner hidden under rank screen")
	hud.hide_clear()
	await frames(2)
	check(hud.sub_panel.visible, "subtitle returns after rank screen closes")
	# --- shop hides subtitles + banner ---
	var shop: Shop = Shop.open(m)
	await frames(2)
	check(not hud.sub_panel.visible and not hud.banner.visible, "subtitle + banner hidden under shop")
	shop.close()
	await frames(2)
	check(hud.sub_panel.visible and hud.banner.visible, "subtitle + banner return after shop closes")
	# --- pause hides subtitles + banner ---
	var pm: PauseMenu = PauseMenu.open(m)
	await frames(2)
	check(not hud.sub_panel.visible and not hud.banner.visible, "subtitle + banner hidden under pause")
	pm.close()
	await frames(2)
	check(hud.sub_panel.visible and hud.banner.visible, "subtitle + banner return after pause closes")
	# --- boss entrance: title card first, bar after it, never both ---
	hud.set_boss(boss)
	hc.current = hc.max_health
	hud.boss_title("THE COLLECTOR", 0.5)
	await frames(3)
	check(hud.banner.visible and hud.banner.text == "THE COLLECTOR" and not hud.boss_box.visible, "boss title shows alone")
	await frames(40)
	check(hud.boss_box.visible and not hud.banner.visible, "boss bar appears when the title ends")
	hud.boss_title("THE COLLECTOR", 2.0)
	hc.current = 70.0
	await frames(2)
	check(hud.boss_box.visible, "an early hit brings the boss bar at once")
	check(not hud.banner.get_global_rect().intersects(hud.stagger_bar.get_global_rect()), "title stays below the boss bar")
	# --- pop text: words spawned on one spot do not cover each other ---
	await frames(60)
	for w in ["GOLDEN MINUTE", "SECOND SAVED", "+25"]:
		PopText.spawn(get_tree().current_scene, player.global_position + Vector3(0, 2.2, 0), w, Color.WHITE)
	await frames(2)
	var same := visible_pops()
	var clash := 0
	for i in same.size():
		for j in range(i + 1, same.size()):
			if PopText.screen_rect(same[i], cam).intersects(PopText.screen_rect(same[j], cam)):
				clash += 1
	check(same.size() == 3 and clash == 0, "3 words on one spot do not overlap (%d shown, %d clashes)" % [same.size(), clash])
	# --- pop text: max 3 alive, <= 40 px tall ---
	var at := player.global_position + Vector3(0, 1.6, 0)
	for i in 4:
		PopText.spawn(get_tree().current_scene, at + Vector3(0.2 * i, 0.2 * i, 0), "POP %d" % i, Color.WHITE)
	await frames(1)
	var pops := visible_pops()
	check(pops.size() <= 3 and pops.size() >= 1, "pop text max 3 alive (got %d)" % pops.size())
	var worst := 0.0
	if cam != null:
		for l in pops:
			var lb := l as Label3D
			var a := cam.unproject_position(lb.global_position)
			var b := cam.unproject_position(lb.global_position + Vector3(0, lb.font_size * lb.pixel_size, 0))
			var h := absf(a.y - b.y) * (get_viewport().get_visible_rect().size.y / maxf(get_viewport().get_visible_rect().size.y, 1.0))
			# unproject gives viewport pixels; scale to the 720-px logical canvas
			h = absf(a.y - b.y)
			worst = maxf(worst, h)
		check(cam != null and worst <= 40.5, "pop text <= 40 px tall on screen (worst %.1f px)" % worst)
	else:
		check(false, "camera exists for pop size check")
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
