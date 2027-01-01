class_name StorySets
extends GreyLevel
## Small film sets for the memories, the prologue and the ending, built from the level kits and the game's own figures.
## MemoryPlayer.layout picks one; caption_shown(i) moves things when a line comes up. Distances: x right, y away, z up.
const HERO := "res://assets/models/debtor/bs3d_hero_debtor.glb"
const FRANK := "res://assets/models/pawnbroker/bs3d_boss_pawnbroker.glb"
var hero: PlayerVisual
var sky: Color = Color(0.015, 0.015, 0.015)
var flash: OmniLight3D
var act: Dictionary = {}          # caption number -> what happens

func caption_shown(i: int) -> void:
	if act.has(i):
		(act[i] as Callable).call()

func person(kind: String, x: float, y: float, yaw_deg: float, clip: StringName = &"Idle", size: float = 1.0, z: float = 0.0) -> Node3D:
	var n: Node3D
	var variant := ""
	if kind == "hero" and layout == "plan" and x < 100.0:
		variant = "res://assets/models/debtor/bs3d_hero_debtor_workshop.glb"
	elif kind == "hero" and layout == "extra":
		variant = "res://assets/models/debtor/bs3d_hero_debtor_dawn.glb"
	elif kind == "frank" and layout == "extra":
		variant = "res://assets/models/pawnbroker/bs3d_frank_dawn.glb"
	elif kind == "mara_real" and layout in ["plan", "extra"]:
		variant = "res://assets/models/npc_mara_real/bs3d_npc_mara_real_%s.glb" % ("workshop" if layout == "plan" else "dawn")
	if kind in ["hero", "frank"] or (not variant.is_empty() and ResourceLoader.exists(variant)):
		var pv := (load("res://player/visual/player_visual.tscn") as PackedScene).instantiate() as PlayerVisual
		pv.model = load(variant if not variant.is_empty() and ResourceLoader.exists(variant) else (HERO if kind == "hero" else FRANK))
		pv.rim = false
		pv.yaw_offset = 0.0
		add_child(pv)
		pv.play(clip)
		n = pv
	else:
		var direct := kind.begins_with("citizen") or kind in ["ito", "young_dexter", "young_orin"]
		var h := HubNpc.spawn(kind if direct else "citizen_a", "" if direct else kind)
		add_child(h)
		h.play_clip(clip)
		n = h
	n.set_meta("film_role", kind)
	n.position = v(x, y, z)
	n.rotation.y = deg_to_rad(yaw_deg)
	n.scale = Vector3.ONE * size
	return n

func lamp(x: float, y: float, z: float, col: Color, energy: float = 2.5, reach: float = 8.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = minf(energy * 0.55, 1.5)
	l.omni_range = reach
	add_child(l)
	l.position = v(x, y, z)
	return l

func _city(x0: float, y0: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 36:
		var x := x0 + rng.randf_range(-60, 60)
		var y := y0 + rng.randf_range(0, 70)
		if absf(x - x0) < 9.0:
			x += 18.0 * signf(x - x0)
		var h := rng.randf_range(5, 20)
		var w := rng.randf_range(5, 9)
		box(x - w * 0.5, x + w * 0.5, y, y + w, -12, h, "env_facade", true)
		for k in 4:
			shine("box", Vector3(0.7, 0.45, 0.1), x + rng.randf_range(-0.4, 0.4) * w, y - 0.08, rng.randf_range(0.5, h - 1.0),
				[Color(1.0, 0.72, 0.35), Color(0.30, 0.9, 0.97), Color(1.0, 0.35, 0.7)][rng.randi() % 3])
	kit("tower", x0, y0 + 62, 0, -4, false, Color.WHITE, 3.0)
	_clock_face(x0, y0 + 49, 26, 9.0)

## A lit round face with two hands, looking towards the camera.
func _clock_face(x: float, y: float, z: float, d: float) -> void:
	shape("ball", Vector3(d * 1.12, d * 1.12, d * 0.05), x, y + 0.1, z - d * 0.06, Color(0.20, 0.15, 0.12))
	shine("ball", Vector3(d, d, d * 0.05), x, y - 0.1, z, Color(0.80, 0.70, 0.48))
	for k in 12:
		var a := TAU * k / 12.0
		shape("box", Vector3(d * 0.03, d * 0.07, d * 0.03), x + sin(a) * d * 0.42, y - d * 0.035, z + d * 0.465 + cos(a) * d * 0.42, Color(0.10, 0.08, 0.08))
	shape("box", Vector3(d * 0.035, d * 0.36, d * 0.03), x, y - d * 0.05, z + d * 0.5, Color(0.10, 0.08, 0.08))
	shape("box", Vector3(d * 0.24, d * 0.035, d * 0.03), x - d * 0.12, y - d * 0.05, z + d * 0.485, Color(0.10, 0.08, 0.08))

func _chamber(x0: float) -> void:
	floor_(x0 - 9, x0 + 9, -6, 10, 0)
	# A continuous shell behind the decorative kit. The side angle on the
	# console sees the west wall, and the overhead insert sees the floor.
	var stone := Color(0.115, 0.145, 0.21)
	shape("box", Vector3(18.4, 7.6, 0.2), x0, 9.65, 0.0, stone)
	shape("box", Vector3(18.4, 7.6, 0.2), x0, -5.9, 0.0, stone)
	shape("box", Vector3(18.4, 0.22, 15.6), x0, 1.9, 7.5, stone)
	for side in [-1.0, 1.0]:
		shape("box", Vector3(0.22, 7.6, 15.6), x0 + side * 9.0, 1.9, 0.0, stone)
		for bay in [-3.0, 0.0, 3.0, 6.0]:
			shape("box", Vector3(0.42, 7.4, 0.55), x0 + side * 8.72, bay, 0.0, Color(0.26,0.21,0.19))
			shine("box", Vector3(0.045, 4.7, 0.08), x0 + side * 8.47, bay, 0.35, Color(0.25,0.64,0.76))
		shine("box", Vector3(0.14, 0.06, 8.6), x0 + side * 1.9, 2.1, 7.35, Color(0.94,0.7,0.42))
	for k in [-6, -2, 2, 6]:
		kit("tower_window" if k in [-6, 6] else "tower_wall", x0 + k, 9.0, 0, 0, false)
	for s in [-1.0, 1.0]:
		kit("tower_pillar", x0 + s * 4.6, 5.0, 0, 0, false)
		kit("tower_statue", x0 + s * 6.8, 6.4, 0, 0, false)
	kit("tower_desk", x0, 3.0, 180, 0, false, Color(0.5, 0.6, 0.9), 1.25)
	shine("box", Vector3(2.0, 0.05, 0.8), x0, 3.0, 1.12, Color(0.3, 0.9, 1.0))
	_clock_face(x0, 8.2, 2.6, 4.4)
	lamp(x0, 1.0, 4.0, Color(1.0, 0.82, 0.55), 3.0, 12.0)
	lamp(x0, 2.6, 1.8, Color(0.3, 0.9, 1.0), 1.6, 4.0)
	flash = lamp(x0, 2.8, 2.2, Color(0.85, 0.97, 1.0), 0.0, 30.0)

func _burst(who: PlayerVisual) -> void:
	flash.light_energy = 2.6
	create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(flash, "light_energy", 0.25, 1.4)
	who.play(&"Death01", 0.8)

# ---------- the failed attempt ----------
func _build_prologue() -> void:
	palette = {"floor": Color(0.34, 0.36, 0.44), "wall": Color(0.20, 0.22, 0.32), "prop": Color(0.3, 0.3, 0.36), "glow": Color(0.2, 0.9, 1.0), "floor_tex": "concrete", "wall_tex": "panels"}
	sky = Color(0.075, 0.075, 0.135)
	zone("zone_a")
	_city(0, 10)
	zone("zone_b")                      # the roof he runs across
	# This is an occupied building's service roof, not a grey strip in empty sky.
	block(396.4, 403.6, -10.5, 40, -21.0, -0.14, -0.14, "env_facade", false, "y", false)
	floor_(396.4, 403.6, -10.5, 40, 0)
	for side in [-1.0, 1.0]:
		var edge: float = 400.0 + side * 3.47
		shape("box", Vector3(0.18,0.47,50.3), edge, 14.75, 0.0, Color(0.22,0.25,0.29))
		shape("box", Vector3(0.28,0.065,50.3), edge, 14.75, 0.47, Color(0.37,0.38,0.36))
		for bay in 7:
			var yy := -6.0 + float(bay) * 6.35
			# Neighbouring blocks sit below the runner and step down to street level.
			var bx: float = 400.0 + side * (8.7 + float(bay % 2) * 1.1)
			var hh := -1.2 + float((bay + (1 if side>0 else 0)) % 3) * 1.75
			block(bx-2.6,bx+2.6,yy-2.8,yy+2.7,-22.0,hh,hh,"env_facade",false,"y",false)
			shape("box",Vector3(5.4,0.15,5.72),bx,yy,hh,Color(0.33,0.36,0.37))
			for win in 2:
				shape("box",Vector3(0.62,0.60,0.04),bx-0.83+1.4*win,yy-2.83,hh-1.27,Color(0.50,0.44,0.34) if bay%3!=0 else Color(0.28,0.36,0.39))
	for yy in [-4.0, 9.0, 23.0]:
		# Louvred roof plant below shoulder level; no full-size garbage skips on the route.
		shape("box",Vector3(1.12,0.50,1.35),402.28,yy,0,Color(0.27,0.33,0.34))
		shape("box",Vector3(1.18,0.07,1.43),402.28,yy,0.50,Color(0.48,0.49,0.46))
		for louvre in 4:
			shape("box",Vector3(0.82,0.039,0.04),402.28,yy-0.688,0.11+louvre*0.085,Color(0.12,0.17,0.20))
		shape("tube",Vector3(0.15,0.76,0.15),397.07,yy+3.0,0,Color(0.37,0.35,0.32))
		shape("tube",Vector3(0.23,0.08,0.23),397.07,yy+3.0,0.76,Color(0.45,0.46,0.43))
	_city(400, 40)
	hero = person("hero", 400, -4, 180, &"Sprint") as PlayerVisual
	lamp(400, 4, 5, Color(0.4, 0.6, 1.0), 3.0, 16.0)
	lamp(400, 20, 5, Color(1.0, 0.4, 0.7), 3.0, 16.0)
	zone("zone_c")
	_chamber(200)
	var inside := person("hero", 200, 1.4, 180) as PlayerVisual
	hero.set_meta("film_role", "roof_runner")
	inside.set_meta("film_role", "console_dexter")
	zone("zone_d")
	floor_(95, 105, -4, 8, 0)
	# A shaded, physical market stall: no featureless full-white emissive window behind the actors.
	block(95,105,4.85,5.15,0.0,3.8,3.8,"env_facade",false,"y",false)
	shape("box",Vector3(4.6,2.55,0.12),98.8,4.74,0.0,Color(0.14,0.20,0.22))
	for rail in 11:
		shape("box",Vector3(4.3,0.026,0.06),98.8,4.64,0.30+rail*0.18,Color(0.25,0.31,0.31))
	shape("box",Vector3(4.55,0.17,0.97),98.8,3.8,2.40,Color(0.31,0.19,0.20))
	shape("box",Vector3(4.55,0.15,0.04),98.8,3.30,2.29,Color(0.45,0.29,0.24))
	for xx in [96.65,100.95]:
		shape("box",Vector3(0.09,2.4,0.09),xx,3.31,0,Color(0.34,0.28,0.24))
	shape("box",Vector3(4.20,0.83,0.75),98.8,4.06,0,Color(0.30,0.22,0.20))
	shape("box",Vector3(4.34,0.075,0.83),98.8,4.04,0.83,Color(0.48,0.43,0.36))
	for k in 5:
		var xx:=97.23+float(k)*0.59
		shape("tube",Vector3(0.20,0.27+0.04*float(k%2),0.20),xx,4.10,0.91,Color(0.52,0.45,0.34) if k%2==0 else Color(0.29,0.42,0.39))
	for xx in [97.3,100.2]:
		shape("box",Vector3(0.035,0.24,0.035),xx,3.76,2.19,Color(0.17,0.18,0.19))
		shape("ball",Vector3(0.28,0.31,0.28),xx,3.76,1.90,Color(0.78,0.56,0.34))
		lamp(xx,3.76,1.99,Color(1.0,0.72,0.48),0.9,3.3)
	person("citizen_b", 99.2, 0, 65).set_meta("film_role", "opening_giver")
	person("citizen_a", 100.8, 0, -65).set_meta("film_role", "opening_receiver")
	lamp(100, -1.8, 2.5, Color(0.72, 0.86, 1.0), 2.0, 6.0)
	act[4] = func() -> void:
		# Bind the delayed response to the set so skip cancels it.
		var strike := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		strike.tween_interval(0.70)
		strike.tween_callback(_burst.bind(inside))

# ---------- the old workshop ----------
func _workshop() -> void:
	palette = {"floor": Color(0.40, 0.33, 0.26), "wall": Color(0.42, 0.30, 0.24), "prop": Color(0.4, 0.3, 0.2), "glow": Color(1, 0.6, 0.3), "floor_tex": "panels", "wall_tex": "brick"}
	zone("zone_a")
	floor_(-5, 5, -4, 5, 0)
	box(-5, 5, 4.6, 5.0, 0, 4.2, "env_facade", true)
	box(-5.4, -5, -4, 5, 0, 4.2, "env_facade", true)
	box(5, 5.4, -4, 5, 0, 4.2, "env_facade", true)
	kit("row_workbench", 1.4, 4.0, 0, 0, false, Color.WHITE, 1.2)
	kit("row_bookcase", -2.6, 4.1, 0, 0, false, Color.WHITE, 0.8)
	kit("row_gear_big", 3.9, 4.4, 0, 2.7, false, Color.WHITE, 0.5)
	shape("tube", Vector3(0.7, 0.9, 0.7), 0, 1.0, 0, Color(0.30, 0.28, 0.28))          # the heater
	shine("tube", Vector3(0.72, 0.30, 0.72), 0, 1.0, 0.3, Color(1.0, 0.42, 0.12))
	for p in [[-1.7, 1.3], [1.7, 1.4], [0.0, 2.6]]:
		shape("tube", Vector3(0.42, 0.45, 0.42), p[0], p[1], 0, Color(0.42, 0.28, 0.16))
	lamp(0, 0.6, 0.9, Color(1.0, 0.5, 0.2), 3.0, 6.0)
	lamp(1.4, 2.6, 3.0, Color(1.0, 0.82, 0.55), 2.6, 7.0)

func _build_kids() -> void:
	_workshop()
	var young_dex := person("young_dexter", -1.7, 1.3, 70, &"Sitting_Idle", 0.72) as HubNpc
	young_dex.set_meta("film_role", "young_dexter")      # Dexter
	var young_orin := person("young_orin", 1.7, 1.4, -75, &"Sitting_Idle", 0.79) as HubNpc
	young_orin.set_meta("film_role", "young_orin")    # Orin, a head taller
	var girl := (load("res://ui/memory/memory_girl.gd") as GDScript).figure("res://assets/models/vignettes/bs3d_npc_memory_girl.glb", &"B3_Rooftop_Laugh", v(0.0, 2.3, 0.0), 0.0) as Node3D
	girl.scale = Vector3.ONE * 0.76
	add_child(girl)
	girl.set_meta("film_role", "young_mara")
	shape("box", Vector3(0.9, 0.03, 0.9), -0.9, -0.5, 0.02, Color(0.80, 0.16, 0.14), 45)      # the kite, in two halves
	shape("box", Vector3(0.5, 0.03, 0.9), 0.2, -0.8, 0.02, Color(0.80, 0.16, 0.14), 20)
	shape("box", Vector3(0.04, 0.02, 1.6), 0.9, -0.6, 0.02, Color(0.9, 0.8, 0.5), 60)

func _build_plan() -> void:
	_workshop()
	hero = person("hero", -0.9, 1.9, 72) as PlayerVisual
	hero.set_meta("film_role", "plan_dexter")
	person("mara_real", 0.9, 1.8, -72).set_meta("film_role", "plan_mara")
	for i in 5:
		shine("box", Vector3(0.16, 0.16, 0.16), 0.75 + i * 0.32, 3.7, 1.25, Color(0.3, 0.9, 1.0), 20.0 * i)
	lamp(1.4, 3.2, 1.7, Color(0.3, 0.9, 1.0), 1.8, 3.5)
	zone("zone_c")
	_chamber(200)
	var inside := person("hero", 200, 1.4, 180) as PlayerVisual
	inside.set_meta("film_role", "console_dexter")
	act[13] = func() -> void: _burst(inside)

# ---------- after ----------
func _build_city() -> void:
	palette = {"floor": Color(0.46, 0.44, 0.46), "wall": Color(0.36, 0.32, 0.38), "prop": Color(0.4, 0.3, 0.2), "glow": Color(1, 0.8, 0.4), "floor_tex": "asphalt"}
	sky = Color(0.58, 0.46, 0.39)
	zone("zone_a")
	floor_(-9, 9, -8, 60, 0)
	for s in [-1.0, 1.0]:
		for k in 5:
			box(s * (17 + k * 5) - 3, s * (17 + k * 5) + 3, 30 + k * 6, 38 + k * 6, -2, 9 + (k * 7) % 11, "env_facade", true)
	fronts(-7.5, -6, 28, 0, ["shopfront_open", "wall_plain", "shopfront_open"])
	fronts(7.5, -6, 28, 0, ["wall_plain", "shopfront_open", "wall_plain"])
	kit("tower", 0, 64, 0, -2, false, Color.WHITE, 2.6)
	_clock_face(0, 52.4, 24, 7.5)
	lanterns(-7, 2, 7, 4, 4.6, 9, [Color(1.0, 0.8, 0.45), Color(1.0, 0.6, 0.4)])
	lanterns(-7, 14, 7, 12, 4.6, 9, [Color(1.0, 0.8, 0.45), Color(0.5, 0.95, 0.9)])
	person("citizen_b", -2.3, 3.0, 65).set_meta("film_role", "city_giver1")
	person("citizen_a", -1.1, 3.0, -65).set_meta("film_role", "city_receiver1")
	person("marrow", 3.0, 9.0, 65).set_meta("film_role", "city_giver2")
	person("citizen_c", 4.2, 9.0, -65).set_meta("film_role", "city_receiver2")
	person("wife", -3.6, 14.6, 40).set_meta("film_role", "city_giver3")
	person("child", -2.6, 15.6, 155, &"Idle", 0.68).set_meta("film_role", "city_receiver3")
	person("citizen_c", -3.0, 14.0, 0, &"Idle", 0.96)
	person("ilse", -1.9, 14.4, -40, &"Idle", 0.92)
	person("citizen_d", 0.5, 22.0, 180, &"Walk")
	for p in [[-1.7, 3.0], [3.6, 9.0], [-2.8, 14.5]]:
		lamp(p[0], p[1] - 0.6, 1.5, Color(0.5, 0.95, 1.0), 1.2, 2.5)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.82, 0.60)
	sun.light_energy = 0.7
	sun.rotation_degrees = Vector3(-24, 30, 0)
	add_child(sun)

func _build_extra() -> void:
	palette = {"floor": Color(0.46, 0.42, 0.38), "wall": Color(0.42, 0.24, 0.24), "prop": Color(0.4, 0.3, 0.2), "glow": Color(1, 0.8, 0.4), "floor_tex": "paving"}
	zone("zone_a")
	floor_(-12, 12, -8, 10, 0)
	for k in 6:
		kit(["tower_window", "tower_wall"][k % 2] if k != 3 else "tower_door", -10.0 + k * 4.0, 7.0, 0, 0, false)
	for x in [-6.0, 6.0]:
		kit("tower_pillar", x, 3.6, 0, 0, false)
	kit("row_bench", 4.6, 5.6, 0, 0, false, Color.WHITE, 1.2)
	person("frank", 0.6, 3.6, -65, &"Idle").set_meta("film_role", "extra_frank")
	person("child", -0.7, 3.6, 65, &"Idle", 0.68).set_meta("film_role", "extra_nilo")
	for p in [["citizen_b", -2.2], ["citizen_c", -3.4], ["citizen_a", -4.7], ["citizen_d", -6.6]]:
		person(p[0], p[1], 3.6 + 0.15 * sin(p[1] * 3.0), 90)
	person("mara_real", 6.6, 0.6, -72).set_meta("film_role", "extra_mara")
	person("hero", 5.2, 0.4, 72).set_meta("film_role", "extra_dexter")
	# FilmDirection owns the one animated token that travels between their hands.
	lamp(0, 1.8, 2.8, Color(1.0, 0.84, 0.6), 3.4, 9.0)
	lamp(5.8, -1.0, 2.8, Color(1.0, 0.84, 0.6), 2.6, 7.0)
