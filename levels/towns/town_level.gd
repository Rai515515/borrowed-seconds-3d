class_name TownLevel
extends ActLevel
## The two new towns, built from the market kit and coloured shapes, with the marker names hub.gd looks for
## (spawn_player, mission_01_entry, board_interact, light_*). Replace the Level node with a .glb when the art arrives.
const WOOD := Color(0.40, 0.27, 0.16)

func _build_low_tide() -> void:
	palette = {"floor": Color(0.36, 0.33, 0.28), "wall": Color(0.28, 0.40, 0.42), "prop": Color(0.42, 0.34, 0.26), "glow": Color(0.25, 0.95, 0.85), "floor_tex": "panels", "wall_tex": "shutter"}
	zone("zone_hub")
	floor_(-5, 5, -14, -4, 0)
	side_wall(-5, -14, -4, 0, 0)
	side_wall(5, -14, -4, 0, 0)
	end_wall(-14, 5.4, 0, false)
	floor_(-17, 17, -4, 26, 0)
	for s in [-1.0, 1.0]:
		side_wall(s * 17, -4, 26, 0, 0)
		box(minf(s * 5, s * 17.4), maxf(s * 5, s * 17.4), -4.4, -4.0, 0, WALL_H, "env_facade")
		box(minf(s * 5, s * 17.4), maxf(s * 5, s * 17.4), -4.4, -4.0, WALL_H, NET_H, "", true)
		box(minf(s * 7, s * 17.4), maxf(s * 7, s * 17.4), 26.0, 26.4, -1.0, 0.7, "env_props", true)
		box(minf(s * 7, s * 17.4), maxf(s * 7, s * 17.4), 26.0, 26.4, 0.7, NET_H, "", true)
		fronts(s * 17, -4, 26, 0, ["tide_house_a", "tide_house_b", "tide_house_a", "tide_house_b"])
	floor_(-7, 7, 26, 46, 0)
	kerb(-7, 26, 46, 0, 0)
	kerb(7, 26, 46, 0, 0)
	end_wall(46, 7.4, 0, false)
	# shops
	kit("stall", -14.9, 10, 90)
	sign_text("MARROW - GUNS", -16.2, 10, 3.6, 90, Color(0.4, 1.0, 1.0))
	kit("crate_stack", -15.2, 13.2, 90)
	kit("stall", 14.9, 10, -90)
	sign_text("THE GALLEY", 16.2, 10, 3.6, -90, Color(1.0, 0.75, 0.3))
	kit("vending_kiosk", 15.8, 5.5, -90)
	kit("vending_kiosk", -15.8, 5.5, 90)
	kit("sign_clock", -16.6, 18.5, 90, 2.6, false)
	kit("dumpster", -15.4, 22.5, 90)
	kit("trash_bags", 15.6, 1.0, -60)
	# mission board
	kit("sign_board", 16.6, 18, -90, 1.0, false)
	sign_text("JOBS & SAILINGS", 16.3, 18, 2.9, -90, Color(1.0, 0.85, 0.4), 80)
	mark("board_interact", 14.8, 18, 0)
	for i in 3:
		mark("board_slot_%d" % (i + 1), 16.35, 19.3 - i * 1.3, 1.9, Vector3.ONE, -PI / 2)
	# lighthouse in the middle of the square
	shape("tube", Vector3(3.4, 0.6, 3.4), 0, 13, 0, Color(0.45, 0.46, 0.44), 0, true)
	shape("tube", Vector3(1.9, 6.4, 1.9), 0, 13, 0.6, Color(0.82, 0.80, 0.74), 0, true)
	shape("tube", Vector3(1.95, 0.9, 1.95), 0, 13, 2.6, Color(0.62, 0.16, 0.14))
	shape("tube", Vector3(1.8, 0.9, 1.8), 0, 13, 4.8, Color(0.62, 0.16, 0.14))
	shine("tube", Vector3(1.4, 0.8, 1.4), 0, 13, 7.0, Color(1.0, 0.9, 0.6))
	shape("tube", Vector3(2.0, 0.5, 2.0), 0, 13, 7.8, Color(0.20, 0.22, 0.26))
	# nets, barrels, benches, lamps
	for n in [[-5.6, 16.4], [6.0, 22.6]]:
		put("tide_net_rack", n[0], n[1])
	for b in [[-10.5, 23.6], [10.6, 23.8], [11.0, 0.0], [-11.4, -1.6]]:
		put("tide_barrel_stack", b[0], b[1], b[0] * 30.0)
	for l in [[-6.5, 2.0, 90], [6.5, 2.0, -90], [-10.5, 17.0, 90], [10.5, 14.5, -90], [-6.3, 34.0, 90], [6.3, 34.0, -90]]:
		kit("tide_lamp", l[0], l[1], l[2])
	# the ferry gate
	for s in [-1.0, 1.0]:
		shape("box", Vector3(0.8, 5.0, 0.8), s * 3.6, 42.0, 0, Color(0.55, 0.20, 0.14), 0, true)
	shape("box", Vector3(8.4, 0.8, 0.9), 0, 42.0, 5.0, Color(0.55, 0.20, 0.14))
	sign_text("FERRY & DOCKS", 0, 41.4, 5.4, 0, Color(1.0, 0.85, 0.4))
	mark("mission_01_entry", 0, 43.2, 1.5, Vector3(3.0, 1.5, 1.2))
	# boats and stilt houses out on the water
	for b in [[-13, 34, 70], [12.5, 38, 110], [-15, 46, 30]]:
		kit("tide_boat", b[0], b[1], b[2], -2.0, false)
	for b in [[-9.6, 30], [9.8, 44]]:
		kit("tide_buoy", b[0], b[1], 0, -1.8, false)
	for b in [[-6.5, 29], [6.5, 31], [-6.5, 39], [6.5, 40]]:
		kit("tide_bollard", b[0], b[1], 0, 0, false)
	for h in [[-27, 30, 90], [-31, 42, 90], [27, 34, -90], [32, 46, -90], [-26, 54, 60], [24, 58, -60], [-9, 64, 10], [10, 70, -10]]:
		kit("tide_house_a" if int(h[1]) % 4 == 0 else "tide_house_b", h[0], h[1], h[2], -1.6, false)
	kit("tide_crane", 22, 50, 160, -1.6, false)
	var warm := [Color(1.0, 0.7, 0.3), Color(1.0, 0.45, 0.3), Color(0.35, 0.95, 0.85)]
	lanterns(-16.5, 4, -1, 13, 5.4, 9, warm)
	lanterns(16.5, 4, 1, 13, 5.4, 9, warm)
	lanterns(-16.5, 22, -1, 13, 5.4, 9, warm)
	lanterns(16.5, 22, 1, 13, 5.4, 9, warm)
	lanterns(-6.5, 27, 6.5, 33, 4.6, 6, warm)
	for i in 9:
		shine("box", Vector3(1.0, 0.05, 0.12), 0, 27.5 + i * 1.8, 0.01, Color(0.3, 0.95, 0.85))
	shine("box", Vector3(5.6, 0.12, 0.12), 0, 41.5, 4.8, Color(1.0, 0.6, 0.25))
	mark("spawn_player", 0, -11)
	mark("spawn_player_from_mission", 0, 37, 0, Vector3.ONE, PI)
	for l in [["amber", -12, 8], ["amber", 12, 8], ["cyan", 0, 4], ["green", -10, 20], ["cyan", 12, 20], ["amber", 0, 32], ["magenta", 0, 40], ["amber", 0, -9]]:
		light(l[0], l[1], l[2], 3.4)
	_sky(-20, 24, 150, -4)
	water(-20, 110, -1.7)

func _build_winders_row() -> void:
	palette = {"floor": Color(0.42, 0.37, 0.30), "wall": Color(0.46, 0.32, 0.25), "prop": Color(0.42, 0.34, 0.24), "glow": Color(1.0, 0.82, 0.45), "floor_tex": "paving", "wall_tex": "brick"}
	zone("zone_hub")
	floor_(-5, 5, -14, -4, 0)
	side_wall(-5, -14, -4, 0, 0)
	side_wall(5, -14, -4, 0, 0)
	end_wall(-14, 5.4, 0, false)
	floor_(-17, 17, -4, 22, 0)
	floor_(-17, 17, 22, 38, 1.6)
	block(-5, 5, 16.4, 22, 0, 0, 1.6, "env_paving")
	for s in [-1.0, 1.0]:
		side_wall(s * 17, -4, 38, 0, 1.6)
		box(minf(s * 5, s * 17.4), maxf(s * 5, s * 17.4), -4.4, -4.0, 0, WALL_H, "env_facade")
		box(minf(s * 5, s * 17.4), maxf(s * 5, s * 17.4), -4.4, -4.0, WALL_H, NET_H, "", true)
		_row_houses(s, -2.0, 20.0, 0)
		_row_houses(s, 23.5, 36.0, 1.6)
		# railing on the terrace edge
		shape("box", Vector3(11.6, 0.95, 0.18), s * 11.0, 22.15, 1.6, Color(0.24, 0.40, 0.34), 0, true)
	end_wall(38, 17.4, 1.6, true, 6.0, 1.6)
	# shops
	kit("stall", 14.6, 12, -90)
	sign_text("TANSY - COATS", 16.0, 12, 3.7, -90, Color(1.0, 0.45, 0.7))
	kit("stall", -14.6, 25, 90, 1.6)
	sign_text("ILSE - CLOCKS & REPAIRS", -16.0, 25, 5.3, 90, Color(1.0, 0.85, 0.4), 84)
	put("row_workbench", -13.6, 29.2, 90, 1.6)
	kit("row_arch", 0, -3.4, 0, 0, false)
	# sundial fountain, trees, benches
	shape("tube", Vector3(5.0, 0.5, 5.0), 0, 8, 0, Color(0.56, 0.50, 0.40), 0, true)
	shape("tube", Vector3(4.2, 0.1, 4.2), 0, 8, 0.5, Color(0.10, 0.36, 0.42))
	shape("tube", Vector3(1.3, 1.6, 1.3), 0, 8, 0.5, Color(0.56, 0.50, 0.40), 0, true)
	kit("row_sundial", 0, 8, 0, 2.05, false, Color.WHITE, 1.7)
	for t in [[-10, 0.5], [10, 0.5], [-10, 18.5], [10, 18.5], [-6.5, 34.5], [12.5, 34.5]]:
		put("row_tree", t[0], t[1], t[0] * 17.0, top_at(t[0], t[1]), Color.WHITE, 1.55)
	for b in [[-6.4, 5.0, 60], [6.4, 11.0, 60]]:
		put("row_bench", b[0], b[1], b[2], 0, Color.WHITE, 1.15)
	for l in [[-6.3, 15.0, 90], [6.3, 15.0, -90], [-6.3, -1.0, 90], [6.3, -1.0, -90], [-5.6, 30, 90], [5.6, 30, -90]]:
		kit("row_lamp", l[0], l[1], l[2], top_at(l[0], l[1]))
	# mission board
	kit("sign_board", 16.4, 4.0, -90, 1.0, false)
	sign_text("NOTICES", 16.1, 4.0, 2.9, -90, Color(1.0, 0.85, 0.4))
	mark("board_interact", 14.6, 4.0, 0)
	for i in 2:
		mark("board_slot_%d" % (i + 1), 16.15, 4.7 - i * 1.4, 1.9, Vector3.ONE, -PI / 2)
	# big slow gears over the arch, and the arch
	gear_wheel(-5.0, 37.6, 7.4, 1.9, 0.25, Color(0.66, 0.50, 0.24), true)
	gear_wheel(5.0, 37.6, 7.4, 1.9, -0.25, Color(0.66, 0.50, 0.24), true)
	for n in [movers[-1][0], movers[-2][0]]:
		(n as Node3D).rotation = Vector3(PI / 2, 0, 0)
	sign_text("ARCHIVE & WORKSHOP", 0, 37.4, 6.4, 0, Color(1.0, 0.85, 0.4))
	mark("mission_01_entry", 0, 36.4, 3.1, Vector3(2.6, 1.5, 1.2))
	var gold := [Color(1.0, 0.8, 0.4), Color(1.0, 0.6, 0.3)]
	lanterns(-16.4, 2, 16.4, 4, 5.6, 14, gold)
	lanterns(-16.4, 14, 16.4, 13, 5.6, 14, gold)
	lanterns(-16.4, 28, 16.4, 30, 7.0, 14, gold)
	shine("box", Vector3(4.2, 0.12, 0.12), 0, 37.5, 5.3, Color(1.0, 0.7, 0.3))
	mark("spawn_player", 0, -11)
	mark("spawn_player_from_mission", 0, 31, 1.6, Vector3.ONE, PI)
	for l in [["amber", -11, 6], ["magenta", 12, 12], ["amber", 0, 13], ["green", -10, 17], ["amber", -11, 27], ["cyan", 11, 28], ["amber", 0, 34], ["amber", 0, -9], ["cyan", 11, 0]]:
		light(l[0], l[1], l[2], 3.4)
	_sky(-20, 50, 130, 0)

## Clockmakers' houses, a different clock in every gable.
func _row_houses(s: float, y0: float, y1: float, z: float) -> void:
	fronts(s * 17.0, y0 - 1.8, y1 + 1.8, z, ["row_house_a", "row_house_b", "row_house_c"])
