class_name ActLevel
extends GreyLevel
## The missions of Acts Two to Four and the side-job arenas. A mission is a chain of zones (start, a1, alley1, a2, ...);
## chain() builds floors, walls, gates, spawn points and lights from one line per zone, then each mission adds its own things.
## zone line: [width, length, height at the start, height at the end, edge]   edge: "wall", "kerb" (open air, water below)
var Z: Array = []             # after chain(): per zone {y0, y1, z0, z1, w, name}
const SPOTS := [[-0.36, 0.48], [0.36, 0.48], [-0.15, 0.74], [0.15, 0.74], [0.0, 0.58], [-0.37, 0.84], [0.37, 0.84], [0.0, 0.88]]

func chain(rows: Array, closed_h: float = WALL_H) -> void:
	var y := -14.0
	var g := 0
	for i in rows.size():
		var r: Array = rows[i]
		var nm := "zone_start" if i == 0 else ("zone_a%d" % ((i + 1) / 2) if i % 2 == 1 else "zone_alley%d" % (i / 2))
		var y1: float = y + r[1]
		zone(nm)
		var w: float = r[0] * 0.5
		floor_(-w, w, y, y1, r[2], r[3])
		var openings: Array = r[5] if r.size() > 5 else []
		for s in [-1.0, 1.0]:
			if r[4] == "kerb":
				kerb(s * w, y, y1, r[2], r[3])
				if r[2] == r[3]:
					shine("box", Vector3(0.10, 0.06, r[1] - 0.6), s * (w - 0.03), (y + y1) * 0.5, r[2] + 0.36, palette["glow"] * 0.8)
					if i % 2 == 1:
						for k in 2:
							kit(palette.get("lamp", "lamp_post"), s * (w - 0.5), lerpf(y, y1, 0.28 + 0.44 * k), -90.0 * s, r[2], false)
			else:
				var mine := openings.filter(func(o: Array) -> bool: return signf(o[0]) == s).map(func(o: Array) -> Array: return [y + o[1], GATE_W])
				side_wall(s * w, y, y1, r[2], r[3], mine, closed_h)
				if palette.has("fronts"):
					fronts(s * w, y, y1, minf(r[2], r[3]), palette["fronts"], mine)
				_trim(s * w, y, y1, r[2], r[3], mine, i % 2 == 1, closed_h)
				for o in mine:
					_closet(s * w, o[0], 4, 4, r[2])
		if i == 0:
			end_wall(y, w + 0.4, r[2], false, closed_h)
		else:
			g += 1
			end_wall(y, maxf(w, rows[i - 1][0] * 0.5) + 0.4, r[2], true, closed_h, 0.0)
			gate(g, y, r[2])
			if i % 2 == 0 or r[0] > 12.0:
				_end_fronts(y, maxf(w, rows[i - 1][0] * 0.5), r[2])
			glow(-2.2, 2.2, y - 0.26, y - 0.2, r[2] + GATE_H + 0.1, r[2] + GATE_H + 0.25)
		if i % 2 == 1:
			var a := (i + 1) / 2
			arena(a, r[0], y, y1, r[2])
		Z.append({"y0": y, "y1": y1, "z0": r[2], "z1": r[3], "w": r[0], "name": nm})
		y = y1
	zone(Z[-1]["name"])
	end_wall(y, rows[-1][0] * 0.5 + 0.4, rows[-1][3], false, closed_h)
	_end_fronts(y, rows[-1][0] * 0.5, rows[-1][3], true)
	mark("spawn_player", 0, -12)
	mark("mission_end", 0, y - 3.0)

## The tower's walls also cover the wall across the way; the last one has a door you cannot open.
func _end_fronts(y: float, hw: float, z: float, last: bool = false) -> void:
	if not String((palette.get("fronts", [""]) as Array)[0]).begins_with("tower"):
		return
	var x := 4.4
	var k := 0
	while x + 1.9 <= hw + 0.2:
		for s in [-1.0, 1.0]:
			kit("tower_window" if k % 2 == 1 else "tower_wall", s * x, y - 0.26, 0, z, false)
		x += 4.0
		k += 1
	if last:
		kit("tower_door", 0, y - 0.26, 0, z, false)

## Pillars with a light in them, a lit line at head height and tall windows: walls you can judge distance by.
func _trim(x: float, y0: float, y1: float, z0: float, z1: float, skip: Array, big: bool, h: float) -> void:
	if palette.has("fronts"):
		return
	var s := signf(x)
	var n := maxi(int((y1 - y0) / 4.0), 1)
	for i in n + 1:
		var y := lerpf(y0 + 0.4, y1 - 0.4, float(i) / n)
		if skip.any(func(o: Array) -> bool: return absf(o[0] - y) < o[1] * 0.5 + 0.4):
			continue
		var z := lerpf(z0, z1, (y - y0) / (y1 - y0))
		var top := maxf(z0, z1) + h
		shape("box", Vector3(0.5, top - z, 0.5), x + s * 0.05, y, z, (palette["prop"] as Color) * 1.1)
		shine("box", Vector3(0.08, 1.3, 0.12), x - s * 0.23, y, z + 1.9, palette["glow"])
		if big and i < n and h >= 5.0:
			var ym := y + (y1 - y0 - 0.8) / n * 0.5
			if not skip.any(func(o: Array) -> bool: return absf(o[0] - ym) < o[1] * 0.5 + 0.8):
				shape("box", Vector3(0.12, 2.6, 1.9), x - s * 0.02, ym, z + 3.0, (palette["prop"] as Color) * 0.7)
				shine("box", Vector3(0.14, 2.2, 0.7), x - s * 0.04, ym - 0.42, z + 3.2, (palette["glow"] as Color) * 0.45)
				shine("box", Vector3(0.14, 2.2, 0.7), x - s * 0.04, ym + 0.42, z + 3.2, (palette["glow"] as Color) * 0.45)
	if is_equal_approx(z0, z1) and skip.is_empty():
		shape("box", Vector3(0.16, 0.35, y1 - y0), x, (y0 + y1) * 0.5, z0, (palette["prop"] as Color) * 0.8)

## Call after the cover is down: spawn points on the real floor height and three lights a zone.
func finish_zones(cols: Array = ["cyan", "magenta", "amber"], boss_last: bool = false) -> void:
	var k := 0
	for i in Z.size():
		var q: Dictionary = Z[i]
		var L: float = q["y1"] - q["y0"]
		if i % 2 == 1:
			var pts: Array = []
			for sp in SPOTS:
				pts.append(_clear_spot(sp[0] * q["w"], q["y0"] + sp[1] * L, q))
			spawns((i + 1) / 2, pts)
			light(cols[k % cols.size()], -q["w"] * 0.34, q["y0"] + L * 0.3)
			light(cols[(k + 1) % cols.size()], q["w"] * 0.34, q["y0"] + L * 0.6)
			k += 1
		light("amber", 0, q["y1"] - 1.8)
		if i % 2 == 1:
			light(cols[(k + 1) % cols.size()], 0, (q["y0"] + q["y1"]) * 0.5, 5.0)

## Move a spawn point off any solid thing that stands on it.
func _clear_spot(x: float, y: float, q: Dictionary) -> Array:
	for off in [[0, 0], [1.8, 0], [-1.8, 0], [0, -2.0], [2.6, -2.0], [-2.6, -2.0], [0, 2.0], [3.6, 0], [-3.6, 0], [5.0, 0], [-5.0, 0]]:
		var px: float = clampf(x + off[0], -q["w"] * 0.5 + 1.8, q["w"] * 0.5 - 1.8)
		var py: float = clampf(y + off[1], q["y0"] + 5.0, q["y1"] - 1.8)
		var free := true
		for s in _solids:
			if s[4] > q["z0"] + 0.35 and px > s[0] - 0.8 and px < s[1] + 0.8 and py > s[2] - 0.8 and py < s[3] + 0.8:
				free = false
		if free:
			return [px, py]
	return [x, y]

## Shipping container (rust red as made; other colours are the same texture, tinted).
func container(x: float, y: float, z: float, col: Color, turned: bool = false, stack: int = 1) -> void:
	for i in stack:
		var c: Color = CARGO.get(col, Color.WHITE)
		if i > 0:
			c = CARGO.values()[(int(absf(x * 3.0)) + i) % CARGO.size()]
		put("tide_container", x, y, 90.0 if turned else 0.0, z + i * 2.6, c)

## Stilt houses, boats and buoys out on the water on both sides (looks only).
func shore(y0: float, y1: float, level: float, near: float = 24.0) -> void:
	zone("zone_sky")
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var y := y0
	var k := 0
	while y < y1:
		for s in [-1.0, 1.0]:
			var x: float = s * (near + rng.randf_range(0.0, 7.0))
			kit(["tide_house_a", "tide_house_b", "tide_warehouse", "tide_house_b"][k % 4], x, y + rng.randf_range(-1.5, 1.5), -90.0 * s, level + 0.2, false)
			if k % 3 == 0:
				kit("tide_boat", s * (near - 6.5), y + 3.0, rng.randf_range(60, 120), level - 0.35, false)
			elif k % 3 == 1:
				kit("tide_buoy", s * (near - 7.5), y, 0, level - 0.1, false)
			k += 1
		y += 9.0

func water(y0: float, y1: float, level: float) -> void:
	zone("zone_sky")
	var mi := MeshInstance3D.new()
	mi.name = "water"
	var pm := PlaneMesh.new()
	pm.size = Vector2(160, y1 - y0 + 80)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.03, 0.09, 0.12)
	m.metallic = 0.6
	m.roughness = 0.12
	m.emission_enabled = true
	m.emission = Color(0.0, 0.10, 0.14)
	pm.material = m
	mi.mesh = pm
	add_child(mi)
	mi.position = v(0, (y0 + y1) * 0.5, level)

var refuges: Array[Vector3] = []      # tops of the platforms: dry when the tide is in

func platform(x: float, y: float, w: float, d: float, base: float, h: float = 0.62) -> void:
	refuges.append(v(x, y, base + h))
	box(x - w * 0.5, x + w * 0.5, y - d * 0.5, y + d * 0.5, base - 0.5, base + h, "env_props")
	block(x - w * 0.5, x + w * 0.5, y - d * 0.5 - 1.7, y - d * 0.5, base - 0.5, base, base + h, "env_props")
	block(x - w * 0.5, x + w * 0.5, y + d * 0.5, y + d * 0.5 + 1.7, base - 0.5, base + h, base, "env_props")
	glow(x - w * 0.5, x + w * 0.5, y - 0.06, y + 0.06, base + h, base + h + 0.015)

func gear_wheel(x: float, y: float, z: float, r: float, spin: float, _col: Color, upright: bool = true) -> void:
	_need("row_gear_big")
	var n := Node3D.new()
	add_child(n)
	n.position = v(x, y, z)
	if upright:
		n.rotation.z = PI / 2
	var mi := MeshInstance3D.new()
	mi.mesh = _kit["row_gear_big"][0]
	mi.rotation.x = -PI / 2              # its axle runs along Z; the node turns round its own Y
	mi.scale = Vector3(r / 1.5, r / 1.5, 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	movers.append([n, 0.0, 0.0, spin])

func belt(i: int, x: float, y: float, w: float, l: float, yaw_deg: float, z: float = 0.0) -> void:
	mark("belt_%02d" % i, x, y, z, Vector3(w * 0.5, 1.0, l * 0.5), deg_to_rad(yaw_deg))

# ---------- ACT TWO ----------
const DAMP := Color(0.62, 0.80, 0.76)      # marble that has been under the sea
const RUST := Color(0.55, 0.26, 0.16)
const TEAL := Color(0.16, 0.42, 0.42)
const SAND := Color(0.66, 0.56, 0.34)
const NAVY := Color(0.18, 0.26, 0.42)
const CARGO := {RUST: Color.WHITE, TEAL: Color(0.45, 1.7, 2.3), NAVY: Color(0.38, 1.1, 2.8), SAND: Color(1.25, 2.0, 1.7)}

## Mission 4 on the board, file 6 "Dead Freight": the container docks.
func _build_mission6() -> void:
	palette = {"floor": Color(0.34, 0.38, 0.40), "wall": Color(0.28, 0.36, 0.38), "prop": Color(0.40, 0.36, 0.30), "glow": Color(0.2, 0.95, 0.85), "floor_tex": "concrete", "wall_tex": "shutter", "fronts": ["tide_warehouse"], "lamp": "tide_lamp"}
	chain([[10, 8, 0, 0, "wall"], [26, 24, 0, 0, "wall"], [10, 16, 0, 0, "kerb"], [26, 22, 0, 0, "kerb"], [8, 12, 0, 1.2, "wall"],
		[28, 24, 1.2, 1.2, "kerb"], [8, 10, 1.2, 0, "kerb", []], [28, 26, 0, 0, "wall", [[1, 8]]]])
	zone("zone_a1")
	container(-8, 0, 0, RUST, false, 2)
	container(8.5, 2.5, 0, TEAL, true, 2)
	container(-9.5, 9, 0, SAND, true)
	container(3.0, 6.5, 0, NAVY, false)
	container(8.0, 13.0, 0, RUST, false, 2)
	kit("barrier", -2.5, 12, 20)
	zone("zone_alley1")
	kit("tide_lamp", -4.4, 26, 90)
	kit("tide_lamp", 4.4, 32, -90)
	put("tide_barrel_stack", 3.4, 24, 0)
	for b in [[-4.4, 20], [4.4, 21], [-4.4, 30], [4.4, 28]]:
		kit("tide_bollard", b[0], b[1], 0, 0, false)
	zone("zone_a2")
	for c in [[-8.5, 41], [8.5, 41], [-8.5, 47]]:
		kit("stall", c[0], c[1], 90 if c[0] < 0 else -90)
	put("tide_barrel_stack", 4.0, 45, 15)
	put("tide_net_rack", -2, 43, 0)
	put("tide_net_rack", 9.5, 47.5, 90)
	mark("pod_01", -9.5, 53)
	mark("pod_02", 9.5, 53)
	zone("zone_a3")
	container(-10.5, 77, 1.2, NAVY, true, 2)
	container(10.5, 74, 1.2, RUST, true)
	kit("dumpster", -4, 78, 0, 1.2)
	put("tide_barrel_stack", 5, 81, 0, 1.2)
	put("tide_crane", -8.2, 89.5, 0, 1.2)
	mark("relay_01", 0, 86)
	zone("zone_a4")
	container(-11, 106, 0, TEAL, true, 2)
	container(10.6, 118, 0, SAND, true, 2)
	kit("barrier", -4, 108, 0)
	kit("barrier", 4, 113, 0)
	put("tide_barrel_stack", -8, 118, 90)
	mark("timegate_01", 14.2, 104, 0, Vector3.ONE, PI / 2)
	mark("cache_01", 17, 104, 0)
	finish_zones(["cyan", "green", "amber"])
	_sky(-20, 130, 190, -4)
	water(-20, 130, -1.6)
	shore(10, 120, -1.6)

## File 7 "Night Ferry": the boat crosses the harbour while you fight on it.
func _build_mission7() -> void:
	palette = {"floor": Color(0.38, 0.33, 0.28), "wall": Color(0.36, 0.38, 0.42), "prop": Color(0.40, 0.42, 0.45), "glow": Color(1.0, 0.72, 0.3), "floor_tex": "panels", "wall_tex": "panels", "lamp": "tide_lamp"}
	chain([[10, 8, 0, 0, "kerb"], [20, 24, 0, 0, "kerb"], [8, 11, 0, 1.6, "wall"], [20, 28, 1.6, 1.6, "kerb"], [8, 11, 1.6, 0, "wall"], [22, 26, 0, 0, "kerb"]])
	zone("zone_a1")
	for c in [[-7, 1], [7, 6], [-6.5, 12]]:
		shape("box", Vector3(1.9, 1.25, 4.0), c[0], c[1], 0, [RUST, TEAL, SAND][int(c[1]) % 3], 0, true)      # parked cars
		shape("box", Vector3(1.6, 0.55, 2.0), c[0], c[1], 1.25, Color(0.12, 0.14, 0.18))
	put("tide_barrel_stack", 3.0, 12.5, 0)
	put("tide_net_rack", -3.0, 6.0, 0)
	zone("zone_a2")
	for y in [34.0, 42.0, 50.0]:
		for x in [-6.6, 6.6]:
			shape("box", Vector3(3.2, 0.45, 0.6), x, y, 1.6, Color(0.42, 0.28, 0.16), 0, true)               # benches
			shape("box", Vector3(3.2, 0.5, 0.12), x, y + 0.32, 2.0, Color(0.42, 0.28, 0.16))
	shape("tube", Vector3(1.8, 5.0, 1.8), 0, 43, 1.6, Color(0.62, 0.20, 0.14), 0, true)                     # funnel
	zone("zone_a3")
	put("tide_barrel_stack", -6, 75, 0)
	put("tide_barrel_stack", 7, 80, 90)
	kit("tide_boat", -8.0, 87, 90, 0.0, true)
	shape("tube", Vector3(1.3, 0.9, 1.3), 0, 79, 0, Color(0.3, 0.32, 0.36), 0, true)
	kit("barrier", -3, 85, 0)
	finish_zones(["amber", "cyan", "magenta"])
	water(-30, 110, -1.8)
	zone("zone_sky")
	block(-6, 6, 215, 229, -30.0, 34, 34, "env_facade", false, "y", false)
	# the far shore slides past on both sides; foam runs along the hull
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 10:
		for s in [-1.0, 1.0]:
			var n := MeshInstance3D.new()
			var bm := BoxMesh.new()
			var h := rng.randf_range(6, 18)
			bm.size = Vector3(rng.randf_range(7, 12), h, 12)
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.10, 0.12, 0.18)
			m.emission_enabled = true
			m.emission = [Color(1.0, 0.7, 0.3), Color(0.1, 0.7, 0.9), Color(0.9, 0.2, 0.6)][k % 3]
			m.emission_energy_multiplier = 0.05
			bm.material = m
			n.mesh = bm
			add_child(n)
			n.position = Vector3(s * rng.randf_range(34, 50), h * 0.5 - 2.0, -110 + k * 22.0)
			movers.append([n, 5.0, 220.0, 0.0])
	_need("tide_buoy")
	for k in 6:   # small boats and buoys go by close to the rail
		var n := MeshInstance3D.new()
		n.mesh = _kit["tide_buoy" if k % 3 != 0 else "tide_boat"][0]
		add_child(n)
		n.position = Vector3((-1.0 if k % 2 == 0 else 1.0) * rng.randf_range(15.5, 22.0), -1.9, -70 + k * 23.0)
		n.rotation.y = 0.6 * k
		movers.append([n, 8.0, 150.0, 0.0])
	for k in 14:
		for s in [-1.0, 1.0]:
			var f := MeshInstance3D.new()
			var fm := BoxMesh.new()
			fm.size = Vector3(0.7, 0.05, rng.randf_range(2, 5))
			var mm := StandardMaterial3D.new()
			mm.albedo_color = Color(0.6, 0.8, 0.85)
			mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			fm.material = mm
			f.mesh = fm
			add_child(f)
			f.position = Vector3(s * rng.randf_range(12.5, 17.0), -1.75, -70 + k * 10.0)
			movers.append([f, 9.0, 180.0, 0.0])

## File 8 "The Drowned Bank": the tide comes in; stand on the desks. Boss: the Harbourmaster.
func _build_mission8() -> void:
	palette = {"floor": Color(0.40, 0.42, 0.40), "wall": Color(0.36, 0.42, 0.40), "prop": Color(0.46, 0.38, 0.26), "glow": Color(0.2, 0.9, 1.0), "floor_tex": "paving", "wall_tex": "concrete"}
	chain([[10, 8, 0, 0, "wall"], [26, 24, 0, 0, "wall"], [8, 12, 0, 0, "wall", [[-1, 6]]], [26, 24, 0, 0, "wall"], [8, 12, 0, 0, "wall"], [32, 32, 0, 0, "wall"]], 6.0)
	zone("zone_a1")
	platform(-7.5, 6, 4.4, 4.4, 0)
	platform(7.5, 6, 4.4, 4.4, 0)
	platform(0, 12.5, 4.4, 3.6, 0)
	for x in [-10.5, 10.5]:
		for y in [-1.0, 14.0]:
			put("tower_pillar", x, y, 0, 0, DAMP)
	mark("tide_01", 0, 6, 0, Vector3(13, 1, 12))
	zone("zone_a2")
	platform(-7, 38, 5, 4, 0)
	platform(7, 38, 5, 4, 0)
	platform(-7, 48.5, 5, 4, 0)
	platform(7, 48.5, 5, 4, 0)
	mark("tide_02", 0, 42, 0, Vector3(13, 1, 12))
	mark("relay_01", 0, 51.5)
	for x in [-11.6, 11.6]:
		kit("tower_lamp", x, 33, 0)
	zone("zone_a3")
	for a in 8:
		var an := TAU * (a + 0.5) / 8.0
		put("tower_pillar", sin(an) * 14.4, 82 + cos(an) * 14.4, 0, 0, DAMP)
	shape("tube", Vector3(9.0, 0.4, 9.0), 0, 97.4, 1.0, Color(0.62, 0.52, 0.26))
	glow(-3, 3, 97.2, 97.3, 6.2, 6.5)
	mark("timegate_01", -4.2, 24, 0, Vector3.ONE, PI / 2)
	mark("cache_01", -7, 24, 0)
	finish_zones(["cyan", "green", "cyan"], true)
	_sky(-20, 110, 160, -4)

# ---------- ACT THREE ----------
const OAK := Color(0.85, 1.6, 1.3)          # the tower's red desk, as brown wood
## File 9 "Paper Trail": the city archive. The bookcases never stop moving.
func _build_mission9() -> void:
	palette = {"floor": Color(0.42, 0.36, 0.28), "wall": Color(0.44, 0.34, 0.26), "prop": Color(0.46, 0.34, 0.22), "glow": Color(1.0, 0.82, 0.45), "floor_tex": "paving", "wall_tex": "brick", "lamp": "row_lamp"}
	chain([[10, 8, 0, 0, "wall"], [24, 22, 0, 0, "wall"], [8, 12, 0, 0, "wall"], [26, 24, 0, 0, "wall"], [8, 12, 0, 0, "wall", [[1, 6]]], [24, 24, 0, 0, "wall"],
		[8, 12, 0, 0, "wall"], [28, 26, 0, 0, "wall"]], 6.0)
	for i in [1, 3, 5, 7]:
		var q: Dictionary = Z[i]
		zone(q["name"])
		for s in [-1.0, 1.0]:
			fronts(s * q["w"] * 0.5, q["y0"] + 0.6, q["y1"] - 0.6, 0.0, ["row_bookcase"])
			kit("row_lamp", s * (q["w"] * 0.5 - 0.9), q["y0"] + 0.9, 0, 0, false)
	zone("zone_a1")
	put("row_bench", -5, 3, 0)
	put("tower_desk", 3.5, 7, 0, 0, OAK, 1.3)
	mark("relay_01", 0, 13)
	zone("zone_a2")
	mark("relay_02", 0, 49)
	zone("zone_a3")
	put("tower_desk", -4, 74, 0, 0, OAK, 1.3)
	put("tower_desk", 4, 80, 180, 0, OAK, 1.3)
	mark("relay_03", 0, 85)
	zone("zone_a4")
	put("row_sundial", 0, 112, 0, 0, Color.WHITE, 1.8)
	# bookcases on rails: [x, y, x2, y2], they change place every few seconds
	var w := [[-6, 36.5, -9, 36.5], [6, 36.5, 1.5, 36.5], [-6, 45.0, -1.5, 45.0], [6, 45.0, 9, 45.0], [-8, 105, -3.5, 105], [8, 105, 10.2, 105]]
	for i in w.size():
		var mv := _mover("shift_wall_%02d" % (i + 1), Vector3(6, 3, 0.6), v(w[i][0], w[i][1], 0), "env_props", true)
		_need("row_bookcase")
		var case := ArrayMesh.new()          # one long bookcase, as big as the box that blocks the way
		var src: Mesh = _kit["row_bookcase"][0]
		for k in src.get_surface_count():
			var st := SurfaceTool.new()
			st.append_from(src, k, Transform3D(Basis.from_scale(Vector3(6.0 / 4.2, 3.2 / 3.77, 0.62 / 1.08)), Vector3(0, 0, -0.03)))
			st.commit(case)
			case.surface_set_material(k, src.surface_get_material(k))
		mv.mesh = case
		mark("shift_wall_%02d_open" % (i + 1), w[i][2], w[i][3], 0)
	set_meta("shift_every", 8.0)
	mark("timegate_01", 4.2, 59, 0, Vector3.ONE, PI / 2)
	mark("cache_01", 7, 59, 0)
	finish_zones(["amber", "green", "amber"])
	_sky(-20, 130, 190, 0)

## File 10 "The Old Workshop": belts carry you, gears turn. Boss: the Foreman.
func _build_mission10() -> void:
	palette = {"floor": Color(0.38, 0.34, 0.30), "wall": Color(0.40, 0.28, 0.24), "prop": Color(0.46, 0.40, 0.30), "glow": Color(1.0, 0.5, 0.2), "floor_tex": "panels", "wall_tex": "brick"}
	chain([[10, 8, 0, 0, "wall"], [26, 24, 0, 0, "wall"], [8, 12, 0, 0, "wall", [[1, 6]]], [26, 26, 0, 0, "wall"], [8, 12, 0, 0, "wall"], [26, 24, 0, 0, "wall"], [8, 12, 0, 0, "wall"], [32, 32, 0, 0, "wall"]], 7.0)
	zone("zone_a1")
	belt(1, -7, 7, 4, 16, 0)
	belt(2, 7, 7, 4, 16, 180)
	put("row_workbench", 0, 5, 0)
	kit("crate_stack", -0.5, 13, 90)
	zone("zone_a2")
	belt(3, 0, 38, 20, 4, 90)
	belt(4, 0, 48, 20, 4, -90)
	shape("tube", Vector3(2.6, 1.1, 2.6), 0, 43, 0, Color(0.45, 0.34, 0.20), 0, true)
	mark("relay_01", -9.5, 53)
	mark("relay_02", 9.5, 53)
	zone("zone_a3")
	belt(5, -8, 80, 4, 16, 180)
	belt(6, 8, 80, 4, 16, 0)
	put("row_workbench", 0, 82, 0, 0, Color.WHITE, 1.35)      # the old bench: the key is cut here
	for x in [-1.9, 1.9]:
		kit("row_lamp", x, 83.2, 0, 0, true)
	for i in [1, 3, 5, 7]:
		var q: Dictionary = Z[i]
		for k in 3:
			var s := -1.0 if k % 2 == 0 else 1.0
			gear_wheel(s * (q["w"] * 0.5 - 0.1), q["y0"] + 5.0 + k * 7.0, 4.6, 1.6 + 0.5 * k, 0.6 * s * (1.0 + 0.4 * k), Color(0.62, 0.45, 0.22))
	mark("timegate_01", 4.2, 24, 0, Vector3.ONE, PI / 2)
	mark("cache_01", 7, 24, 0)
	finish_zones(["amber", "magenta", "amber"], true)
	_sky(-20, 140, 200, 0)

# ---------- ACT FOUR ----------
## File 11 "The Long Stair": up the inside of the Clock Tower, every landing higher than the last.
func _build_mission11() -> void:
	_tower_palette()
	chain([[12, 8, 0, 0, "wall"], [24, 22, 0, 0, "wall"], [8, 14, 0, 3.0, "wall"], [24, 22, 3.0, 3.0, "wall"], [8, 14, 3.0, 6.0, "wall"], [26, 24, 6.0, 6.0, "wall"],
		[8, 14, 6.0, 9.0, "wall"], [26, 24, 9.0, 9.0, "wall"], [8, 14, 9.0, 12.0, "wall"], [28, 28, 12.0, 12.0, "wall"]], 8.0)
	for i in [1, 3, 5, 7, 9]:
		var q: Dictionary = Z[i]
		zone(q["name"])
		for s in [-1.0, 1.0]:
			_statue(s * (q["w"] * 0.5 - 1.4), q["y0"] + 4.0, q["z0"])
			_statue(s * (q["w"] * 0.5 - 1.4), q["y1"] - 4.0, q["z0"])
		gear_wheel(-q["w"] * 0.5 + 0.15, q["y0"] + 11.0, q["z0"] + 6.0, 1.8, 0.4, Color(0.66, 0.52, 0.26))
	zone("zone_a2")
	put("tower_desk", -1.7, 41, 0, 3.0)
	put("tower_desk", 1.7, 41, 0, 3.0)
	zone("zone_a3")
	for c in [[-6, 75], [6, 75], [-6, 84], [6, 84]]:
		put("tower_pillar", c[0], c[1], 0, 6.0)
	zone("zone_a4")
	belt(1, 0, 118, 18, 4, 90, 9.0)
	finish_zones(["amber", "magenta", "amber"])
	_sky(-20, 20, 420, 0)      # we are inside the Clock Tower: its outline used to stand in the second landing

## File 12 "The Board": the hall of faces. Boss: Echo.
func _build_mission12() -> void:
	_tower_palette()
	chain([[12, 8, 0, 0, "wall"], [26, 26, 0, 0, "wall"], [8, 12, 0, 1.2, "wall"], [32, 32, 1.2, 1.2, "wall"]], 8.0)
	zone("zone_a1")
	shape("box", Vector3(3.0, 0.9, 11.0), 0, 8, 0, Color(0.34, 0.12, 0.14), 0, true)       # the board's long table
	for s in [-1.0, 1.0]:
		for k in 4:
			shape("box", Vector3(0.7, 1.3, 0.7), s * 2.6, 4.0 + k * 2.8, 0, Color(0.16, 0.10, 0.12), 0, true)
			_statue(s * 11.6, -1.0 + k * 6.4, 0)
	zone("zone_a2")
	for a in 12:   # mirrors all round: he fights himself here
		var an := TAU * a / 12.0
		if absf(cos(an) + 1.0) < 0.2:
			continue
		shape("box", Vector3(2.6, 4.5, 0.15), sin(an) * 14.8, 48 + cos(an) * 14.8, 1.2, Color(0.74, 0.60, 0.30), rad_to_deg(-an))
		shape("box", Vector3(2.3, 4.2, 0.18), sin(an) * 14.75, 48 + cos(an) * 14.75, 1.35, Color(0.30, 0.38, 0.46), rad_to_deg(-an), false, "mirror")
	finish_zones(["amber", "magenta"], true)
	_sky(-20, 20, 90, 0)

func _tower_palette() -> void:
	palette = {"floor": Color(0.40, 0.32, 0.30), "wall": Color(0.42, 0.24, 0.24), "prop": Color(0.46, 0.38, 0.26), "glow": Color(1.0, 0.78, 0.35), "floor_tex": "paving", "wall_tex": "panels", "fronts": ["tower_wall", "tower_window"], "lamp": "tower_lamp"}

func _statue(x: float, y: float, z: float) -> void:
	put("tower_statue", x, y, -90.0 * signf(x), z, Color.WHITE, 0.95)

# ---------- side jobs: one room, dressed for the town that asked ----------
func _build_job() -> void:
	var town := String(get_tree().root.get_meta("job_town", "market"))
	match town:
		"tide":
			palette = {"floor": Color(0.34, 0.38, 0.40), "wall": Color(0.28, 0.36, 0.38), "prop": Color(0.40, 0.36, 0.30), "glow": Color(0.2, 0.95, 0.85), "floor_tex": "concrete", "wall_tex": "shutter", "fronts": ["tide_warehouse"]}
		"row":
			palette = {"floor": Color(0.42, 0.36, 0.28), "wall": Color(0.44, 0.34, 0.26), "prop": Color(0.46, 0.34, 0.22), "glow": Color(1.0, 0.82, 0.45), "floor_tex": "paving", "wall_tex": "brick", "fronts": ["row_house_a", "row_house_b", "row_house_c"]}
		_:
			palette = {"floor": Color(0.36, 0.34, 0.40), "wall": Color(0.34, 0.28, 0.34), "prop": Color(0.42, 0.38, 0.34), "glow": Color(1.0, 0.3, 0.7), "floor_tex": "asphalt", "wall_tex": "brick", "fronts": ["shopfront_shut", "wall_plain", "shopfront_open"]}
	chain([[10, 8, 0, 0, "wall"], [28, 28, 0, 0, "wall"]])
	zone("zone_a1")
	if town == "tide":
		container(-9.5, 6, 0, TEAL, true, 2)
		container(9, 14, 0, RUST, true)
		kit("crate_stack", 4, 5, 0)
	elif town == "row":
		for c in [[-8, 4], [8, 4], [-8, 15], [8, 15]]:
			put("row_tree", c[0], c[1], c[1] * 20.0, 0, Color.WHITE, 1.5)
	else:
		kit("stall", -10, 6, 90)
		kit("dumpster", 9.5, 12, -90)
		kit("vending_kiosk", 11.5, 4, -90)
		kit("crate_stack", -4, 14, 0)
	finish_zones(["magenta", "cyan", "amber"])
	_sky(-20, 30, 70, 0)
