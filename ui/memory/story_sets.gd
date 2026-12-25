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
	if kind in ["hero", "frank"]:
		var pv := (load("res://player/visual/player_visual.tscn") as PackedScene).instantiate() as PlayerVisual
		pv.model = load(HERO if kind == "hero" else FRANK)
		pv.yaw_offset = 0.0
		add_child(pv)
		pv.play(clip)
		n = pv
	else:
		var h := HubNpc.spawn("citizen_a" if not kind.begins_with("citizen") and kind != "ito" else kind, "" if kind.begins_with("citizen") or kind == "ito" else kind)
		add_child(h)
		h.play_clip(clip)
		n = h
	n.position = v(x, y, z)
	n.rotation.y = deg_to_rad(yaw_deg)
	n.scale = Vector3.ONE * size
	return n

func lamp(x: float, y: float, z: float, col: Color, energy: float = 2.5, reach: float = 8.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	add_child(l)
	l.position = v(x, y, z)
	return l

func _city(x0: float, y0: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 60:
		var x := x0 + rng.randf_range(-60, 60)
		var y := y0 + rng.randf_range(0, 70)
		if absf(x - x0) < 9.0:
			x += 18.0 * signf(x - x0)
		var h := rng.randf_range(5, 20)
		var w := rng.randf_range(5, 9)
		box(x - w * 0.5, x + w * 0.5, y, y + w, -12, h, "env_facade", true)
		for k in 7:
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
	flash.light_energy = 40.0
	create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(flash, "light_energy", 0.6, 1.4)
	who.play(&"Death01", 0.8)

# ---------- the failed attempt ----------
func _build_prologue() -> void:
	palette = {"floor": Color(0.34, 0.36, 0.44), "wall": Color(0.20, 0.22, 0.32), "prop": Color(0.3, 0.3, 0.36), "glow": Color(0.2, 0.9, 1.0), "floor_tex": "concrete", "wall_tex": "panels"}
	sky = Color(0.045, 0.02, 0.09)
	zone("zone_a")
	_city(0, 10)
	zone("zone_b")                      # the roof he runs across
	floor_(397, 403, -10, 40, 0)
	for y in [0.0, 12.0, 26.0]:
		kit("dumpster", 398.4, y, 90, 0, false)
		kit("lamp_post", 402.6, y + 4.0, -90, 0, false)
	_city(400, 40)
	hero = person("hero", 400, -4, 180, &"Sprint") as PlayerVisual
	lamp(400, 4, 5, Color(0.4, 0.6, 1.0), 3.0, 16.0)
	lamp(400, 20, 5, Color(1.0, 0.4, 0.7), 3.0, 16.0)
	zone("zone_c")
	_chamber(200)
	var inside := person("hero", 200, 1.4, 180) as PlayerVisual
	act[3] = func() -> void: create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(hero, "position", v(400, 34, 0), 6.5)
	act[4] = func() -> void:
		await get_tree().create_timer(0.7, true).timeout
		if is_inside_tree():
			_burst(inside)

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
	for p in [[-1.5, 0.4], [1.5, 0.4], [0.0, 2.6]]:
		shape("tube", Vector3(0.42, 0.45, 0.42), p[0], p[1], 0, Color(0.42, 0.28, 0.16))
	lamp(0, 0.6, 0.9, Color(1.0, 0.5, 0.2), 3.0, 6.0)
	lamp(1.4, 2.6, 3.0, Color(1.0, 0.82, 0.55), 2.6, 7.0)

func _build_kids() -> void:
	_workshop()
	(person("child", -1.7, 1.3, 70, &"Idle_Talking", 0.98) as HubNpc).tint_body(Color(0.55, 0.75, 1.1))      # Dexter
	(person("child", 1.7, 1.4, -75, &"Idle_Talking", 1.10) as HubNpc).tint_body(Color(1.1, 0.62, 0.42))    # Orin, a head taller
	var girl := (load("res://ui/memory/memory_girl.gd") as GDScript).figure("res://assets/models/vignettes/bs3d_npc_memory_girl.glb", &"B3_Rooftop_Laugh", v(0.0, 2.3, 0.0), 0.0) as Node3D
	add_child(girl)
	shape("box", Vector3(0.9, 0.03, 0.9), -0.9, -0.5, 0.02, Color(0.80, 0.16, 0.14), 45)      # the kite, in two halves
	shape("box", Vector3(0.5, 0.03, 0.9), 0.2, -0.8, 0.02, Color(0.80, 0.16, 0.14), 20)
	shape("box", Vector3(0.04, 0.02, 1.6), 0.9, -0.6, 0.02, Color(0.9, 0.8, 0.5), 60)

func _build_plan() -> void:
	_workshop()
	hero = person("hero", -0.9, 1.9, 150) as PlayerVisual
	person("mara_real", 0.9, 1.8, 215)
	for i in 5:
		shine("box", Vector3(0.16, 0.16, 0.16), 0.75 + i * 0.32, 3.7, 1.25, Color(0.3, 0.9, 1.0), 20.0 * i)
	lamp(1.4, 3.2, 1.7, Color(0.3, 0.9, 1.0), 1.8, 3.5)
	zone("zone_c")
	_chamber(200)
	var inside := person("hero", 200, 1.4, 180) as PlayerVisual
	act[13] = func() -> void: _burst(inside)

# ---------- after ----------
func _build_city() -> void:
	palette = {"floor": Color(0.46, 0.44, 0.46), "wall": Color(0.36, 0.32, 0.38), "prop": Color(0.4, 0.3, 0.2), "glow": Color(1, 0.8, 0.4), "floor_tex": "asphalt"}
	sky = Color(0.93, 0.62, 0.46)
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
	person("citizen_b", -2.3, 3.0, 90, &"Idle_Talking")
	person("citizen_a", -1.1, 3.0, -90)
	person("marrow", 3.0, 9.0, 90, &"Idle_Talking")
	person("citizen_c", 4.2, 9.0, -90)
	person("wife", -3.6, 14.6, 40)
	person("child", -2.6, 15.6, 180)
	person("citizen_c", -3.0, 14.0, 0, &"Idle", 0.96)
	person("ilse", -1.9, 14.4, -40, &"Idle", 0.92)
	person("citizen_d", 0.5, 22.0, 180, &"Walk")
	for p in [[-1.7, 3.0], [3.6, 9.0], [-2.8, 14.5]]:
		shine("ball", Vector3(0.13, 0.13, 0.13), p[0], p[1], 1.05, Color(0.4, 0.95, 1.0))
		lamp(p[0], p[1] - 0.6, 1.5, Color(0.5, 0.95, 1.0), 1.2, 2.5)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.82, 0.60)
	sun.light_energy = 1.1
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
	person("frank", 0.6, 3.6, -90, &"Idle")
	person("child", -0.7, 3.6, 90)
	for p in [["citizen_b", -2.2], ["citizen_c", -3.4], ["citizen_a", -4.7], ["citizen_d", -6.6]]:
		person(p[0], p[1], 3.6 + 0.15 * sin(p[1] * 3.0), 90)
	person("mara_real", 6.6, 0.6, -120)
	person("hero", 5.2, 0.4, -140)
	shine("ball", Vector3(0.12, 0.12, 0.12), -0.05, 3.6, 0.98, Color(0.4, 0.95, 1.0))
	lamp(0, 1.8, 2.8, Color(1.0, 0.84, 0.6), 3.4, 9.0)
	lamp(5.8, -1.0, 2.8, Color(1.0, 0.84, 0.6), 2.6, 7.0)
