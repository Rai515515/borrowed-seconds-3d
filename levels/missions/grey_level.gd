class_name GreyLevel
extends Node3D
## Walkable grey-box level built in code from docs/ART order book 9.x sizes, with the SAME node names as the final .glb
## (zone_*, gate_NN, arena_NN_zone, spawn_*, relay_NN, pod_NN, timegate_01 ...). When the real level arrives, replace
## this node in the mission scene with the .glb; no other code changes.
## Every number here is in the order book's metres: x = left/right, y = forward, z = up. v() turns them into Godot's axes.
@export var layout: String = "mission2"
const WALL_H := 4.0
const NET_H := 9.0            # invisible wall above the visible one: nobody jumps out of the world
const GATE_W := 4.0
const GATE_H := 3.6
const DEEP := 3.0             # floors are thick slabs, so gaps and pits have closed sides

var palette := {"floor": Color(0.34, 0.36, 0.42), "wall": Color(0.30, 0.32, 0.40), "prop": Color(0.42, 0.40, 0.38), "glow": Color(0.1, 0.85, 1.0)}
var _mats: Dictionary = {}
var _st: Dictionary = {}      # zone -> {material name -> SurfaceTool}
var _bodies: Dictionary = {}  # body name -> StaticBody3D
var _zone: String = ""
var _solids: Array = []       # [x0, x1, y0, y1, z at y0, z at y1, axis] tops, for dropping markers on the floor
var _lights: int = 0

func _ready() -> void:
	call("_build_" + layout)
	_finish()

static func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, z, -y)

# ---------- pieces ----------
func zone(n: String) -> void:
	_zone = n

func _body(props: bool) -> StaticBody3D:
	var key := ("props_%s" if props else "%s_solid") % _zone
	if not _bodies.has(key):
		var b := StaticBody3D.new()
		b.name = key
		add_child(b)
		_bodies[key] = b
	return _bodies[key]

func _tool(mat: String) -> SurfaceTool:
	if not _st.has(_zone):
		_st[_zone] = {}
	if not _st[_zone].has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[_zone][mat] = st
	return _st[_zone][mat]

## Block x0..x1, y0..y1 from z0 up to a top that runs from za to zb (along "y", or along "x"). mat "" = invisible.
func block(x0: float, x1: float, y0: float, y1: float, z0: float, za: float, zb: float, mat: String, props: bool = false, along: String = "y", solid: bool = true) -> void:
	var p: Array[Vector3] = []
	for c in [[x0, y0], [x1, y0], [x1, y1], [x0, y1]]:
		p.append(v(c[0], c[1], z0))
	for c in [[x0, y0], [x1, y0], [x1, y1], [x0, y1]]:
		var far: bool = is_equal_approx(c[1], y1) if along == "y" else is_equal_approx(c[0], x1)
		p.append(v(c[0], c[1], zb if far else za))
	hexa(p, mat, props, solid)
	if mat != "" and solid:
		_solids.append([x0, x1, y0, y1, za, zb, along])

## 8 corners: 0-3 bottom, 4-7 top, same order round.
func hexa(p: Array[Vector3], mat: String, props: bool, solid: bool = true) -> void:
	if mat != "":
		var st := _tool(mat)
		for q in [[4, 5, 6, 7], [0, 3, 2, 1], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
			var a := p[q[0]]
			var b := p[q[1]]
			var c := p[q[2]]
			var d := p[q[3]]
			var nrm := (c - a).cross(b - a).normalized()
			var mid := (p[0] + p[6]) * 0.5
			var flip := nrm.dot((a + c) * 0.5 - mid) < 0.0
			if flip:
				nrm = -nrm
			var ax := nrm.abs()
			for t in ([a, c, b, a, d, c] if flip else [a, b, c, a, c, d]):
				st.set_normal(nrm)
				st.set_uv((Vector2(t.x, t.z) if ax.y > ax.x and ax.y > ax.z else (Vector2(t.z, -t.y) if ax.x > ax.z else Vector2(t.x, -t.y))) * 0.25)
				st.add_vertex(t)
	if solid:
		var cs := CollisionShape3D.new()
		var sh := ConvexPolygonShape3D.new()
		sh.points = PackedVector3Array(p)
		cs.shape = sh
		_body(props).add_child(cs)

func box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, mat: String, props: bool = false) -> void:
	block(x0, x1, y0, y1, z0, z1, z1, mat, props)

func floor_(x0: float, x1: float, y0: float, y1: float, z: float, z2: float = INF) -> void:
	block(x0, x1, y0, y1, z - DEEP, z, z if z2 == INF else z2, "env_paving")

## Wall along y at x (side walls), with openings [[y centre, width], ...] 3.6 m high.
func side_wall(x: float, y0: float, y1: float, z0: float, z1: float, openings: Array = [], h: float = WALL_H) -> void:
	var s := signf(x) * 0.2
	var a := minf(x, x + 2.0 * s)
	var b := maxf(x, x + 2.0 * s)
	var low := minf(z0, z1)
	var high := maxf(z0, z1)
	var at := y0
	var list := openings.duplicate()
	list.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	for o in list:
		var o0: float = o[0] - o[1] * 0.5
		var o1: float = o[0] + o[1] * 0.5
		var oz: float = o[2] if o.size() > 2 else low
		box(a, b, at, o0, low - DEEP, high + h, "env_facade")
		box(a, b, o0, o1, oz + GATE_H, high + h, "env_facade")
		if oz > low:
			box(a, b, o0, o1, low - DEEP, oz, "env_facade")
		at = o1
	box(a, b, at, y1, low - DEEP, high + h, "env_facade")
	box(a, b, y0, y1, high + h, high + NET_H, "", true)

## Roof edge: a 0.5 m kerb you can see and an invisible wall 5 m high.
func kerb(x: float, y0: float, y1: float, z0: float, z1: float) -> void:
	var a := minf(x, x + signf(x) * 0.4)
	var b := maxf(x, x + signf(x) * 0.4)
	block(a, b, y0, y1, minf(z0, z1) - DEEP, z0 + 0.5, z1 + 0.5, "env_facade", true)
	box(a, b, y0, y1, maxf(z0, z1) + 0.5, maxf(z0, z1) + NET_H, "", true)

## Wall across the way at y (half width hw), with a 4 m gate opening in the middle if `door`.
func end_wall(y: float, hw: float, z: float, door: bool = true, h: float = WALL_H, low: float = 0.0) -> void:
	var a := y - 0.2
	var b := y + 0.2
	if door:
		box(-hw, -GATE_W * 0.5, a, b, z - low, z + h, "env_facade")
		box(GATE_W * 0.5, hw, a, b, z - low, z + h, "env_facade")
		box(-GATE_W * 0.5, GATE_W * 0.5, a, b, z + GATE_H, z + h, "env_facade")
	else:
		box(-hw, hw, a, b, z - low, z + h, "env_facade")
	box(-hw, hw, a, b, z + h, z + NET_H, "", true)

func cover(x: float, y: float, w: float, d: float, h: float = 0.85) -> void:
	var z := top_at(x, y)
	box(x - w * 0.5, x + w * 0.5, y - d * 0.5, y + d * 0.5, z, z + h, "env_props", true)

func glow(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	block(x0, x1, y0, y1, z0, z1, z1, "env_glow", true, "y", false)

## Gate N at y: a separate mesh with its own body, modelled closed.
func gate(i: int, y: float, z: float) -> void:
	_need("gate")
	var g := _mover("gate_%02d" % i, Vector3(GATE_W, GATE_H, 0.3), v(0, y, z), "gate", false)
	g.mesh = _kit["gate"][0]
	kit("gate_frame", 0, y, 0, z, false)

func _mover(n: String, size: Vector3, pos: Vector3, mat: String, animatable: bool, yaw: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = _mat(mat)
	mi.mesh = bm
	# origin at the bottom centre, like the final models
	var am := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.append_from(bm, 0, Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5, 0)))
	st.commit(am)
	am.surface_set_material(0, _mat(mat))
	mi.mesh = am
	var body: StaticBody3D = AnimatableBody3D.new() if animatable else StaticBody3D.new()
	if animatable:
		(body as AnimatableBody3D).sync_to_physics = false
	body.name = n + "_body"
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position.y = size.y * 0.5
	body.add_child(cs)
	mi.add_child(body)
	add_child(mi)
	mi.position = pos
	mi.rotation.y = yaw
	return mi

func mark(n: String, x: float, y: float, z: float = INF, scl: Vector3 = Vector3.ONE, yaw: float = 0.0) -> void:
	var e := Node3D.new()
	e.name = n
	add_child(e)
	e.position = v(x, y, top_at(x, y) if z == INF else z)
	e.scale = scl
	e.rotation.y = yaw

func arena(i: int, w: float, y0: float, y1: float, z: float) -> void:
	mark("arena_%02d_zone" % i, 0, (y0 + y1) * 0.5, z + 1.5, Vector3(w * 0.5 - 2.0, 1.5, (y1 - y0) * 0.5 - 2.0))

func spawns(i: int, pts: Array) -> void:
	for k in pts.size():
		mark("spawn_a%d_%02d" % [i, k + 1], pts[k][0], pts[k][1])

func light(col: String, x: float, y: float, h: float = 3.2) -> void:
	_lights += 1
	mark("light_%s_%02d" % [col, _lights], x, y, top_at(x, y) + h)

## Highest walkable top under (x, y), ignoring walls and tall things (anything more than 2.0 m above the lowest).
func top_at(x: float, y: float) -> float:
	var tops: Array[float] = []
	for s in _solids:
		if x >= s[0] and x <= s[1] and y >= s[2] and y <= s[3]:
			var k: float = (y - s[2]) / maxf(s[3] - s[2], 0.001) if s[6] == "y" else (x - s[0]) / maxf(s[1] - s[0], 0.001)
			tops.append(lerpf(s[4], s[5], k))
	if tops.is_empty():
		return 0.0
	tops.sort()
	var best := tops[0]
	for t in tops:
		if t - tops[0] <= 2.0:
			best = t
	return best

# ---------- looks ----------
func _mat(n: String) -> StandardMaterial3D:
	if _mats.has(n):
		return _mats[n]
	var m := StandardMaterial3D.new()
	m.resource_name = n
	m.roughness = 0.85
	match n:
		"env_paving":
			_skin(m, palette.get("floor_tex", "paving"), palette["floor"])
		"env_facade":
			_skin(m, palette.get("wall_tex", "brick"), palette["wall"])
		"env_props":
			_skin(m, palette.get("prop_tex", "panels"), palette["prop"])
		"paint_glow":
			m.vertex_color_use_as_albedo = true
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"paint":
			m.vertex_color_use_as_albedo = true
			m.roughness = 0.6
		"env_glow":
			m.albedo_color = palette["glow"]
			m.emission_enabled = true
			m.albedo_color = palette["glow"] * 0.5
			m.emission = palette["glow"]
			m.emission_energy_multiplier = 0.9   # big panels: bright, not blinding
		"mirror":
			m.albedo_color = Color(0.62, 0.72, 0.82)
			m.metallic = 1.0
			m.roughness = 0.06
			m.emission_enabled = true
			m.emission = Color(0.10, 0.16, 0.24)
		"gate":
			m.albedo_color = Color(0.35, 0.22, 0.08)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.55, 0.12)
			m.emission_energy_multiplier = 0.5
		"shift":
			_skin(m, "panels", Color(0.46, 0.40, 0.52))
	_mats[n] = m
	return m

## Light in the seams of a wall that can move: two rails and a slanted clock hand on both faces.
func _seams(wall: MeshInstance3D, size: Vector3) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.85, 0.35, 1.0)
	var st := SurfaceTool.new()
	for s in [-1.0, 1.0]:
		var z: float = s * (size.z * 0.5 + 0.01)
		for row in [[Vector3(size.x - 0.5, 0.05, 0.02), Vector3(0, 0.28, z), 0.0], [Vector3(size.x - 0.5, 0.05, 0.02), Vector3(0, size.y - 0.25, z), 0.0],
				[Vector3(1.5, 0.07, 0.02), Vector3(-0.35, size.y * 0.5 + 0.2, z), 0.9], [Vector3(0.95, 0.07, 0.02), Vector3(0.42, size.y * 0.5 - 0.1, z), -0.35]]:
			var bm := BoxMesh.new()
			bm.size = row[0]
			st.append_from(bm, 0, Transform3D(Basis(Vector3.BACK, row[2]), row[1]))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	wall.add_child(mi)

## Real street surfaces (Duet's market textures), tinted by the mission's palette. The old palettes were made for a plain
## grey box, so the picture is brightened to keep the same overall light.
func _skin(m: StandardMaterial3D, tex: String, col: Color) -> void:
	var base := "res://assets/models/hub/bs3d_level_hub_%s_" % tex
	m.albedo_texture = load(base + "albedo.jpg")
	m.normal_enabled = true
	m.normal_texture = load(base + "normal.jpg")
	var orm := load(base + "orm.jpg") as Texture2D
	m.roughness = 1.0
	m.roughness_texture = orm
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.albedo_color = Color(col.r * SKIN_GAIN, col.g * SKIN_GAIN, col.b * SKIN_GAIN)
	m.uv1_scale = Vector3(1.0, 1.0, 1.0)

const SKIN_GAIN := 2.4

# ---------- pieces of the four level kits, merged into the zone's mesh ----------
## Piece names start with their kit's name (tide_, row_, tower_); everything else is the Night Market kit.
const KITS := {
	"": "res://assets/models/nightmarket_kit/bs3d_env_nightmarket_kit.glb",
	"tide": "res://assets/models/tide_kit/bs3d_env_tide_kit.glb",
	"row": "res://assets/models/row_kit/bs3d_env_row_kit.glb",
	"tower": "res://assets/models/tower_kit/bs3d_env_tower_kit.glb"}
const KIT_GLOW := 1.5                     # the kits glow at strength 4, which turns every window plain white
static var _kit: Dictionary = {}          # piece -> [Mesh, Array of [Shape3D, Transform3D]]
static var _kits_in: Dictionary = {}

static func _need(piece: String) -> void:
	if _kit.has(piece):
		return
	var k := piece.get_slice("_", 0)
	_load_kit(k if KITS.has(k) and piece != "tower" else "")

static func _load_kit(which: String = "") -> void:
	if _kits_in.has(which):
		return
	_kits_in[which] = true
	var src := (load(KITS[which]) as PackedScene).instantiate()
	var last := ""
	var home := Transform3D.IDENTITY      # the market kit's pieces stand in a row; their solids are measured from the piece
	for n in src.get_children():
		if n is MeshInstance3D:
			last = String(n.name).trim_prefix("bs3d_env_").trim_prefix("bs3d_prop_")
			_kit[last] = [(n as MeshInstance3D).mesh, []]
			home = (n as Node3D).transform.affine_inverse()
			if which != "":
				for i in (n as MeshInstance3D).mesh.get_surface_count():
					var m := (n as MeshInstance3D).mesh.surface_get_material(i) as StandardMaterial3D
					if m.emission_enabled:
						m.emission_energy_multiplier = minf(m.emission_energy_multiplier, KIT_GLOW)
		elif n is StaticBody3D and last != "":
			for c in n.get_children():
				if c is CollisionShape3D:
					_kit[last][1].append([(c as CollisionShape3D).shape, home * (n as Node3D).transform * (c as CollisionShape3D).transform])
	src.free()

## Put a kit piece down. Its front looks along +Z at yaw 0 (towards the start of the level).
func kit(piece: String, x: float, y: float, yaw_deg: float = 0.0, z: float = 0.0, solid: bool = true, tint: Color = Color.WHITE, size: float = 1.0) -> void:
	_need(piece)
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)).scaled(Vector3.ONE * size), v(x, y, z))
	var mesh: Mesh = _kit[piece][0]
	for i in mesh.get_surface_count():
		var mat := mesh.surface_get_material(i) as StandardMaterial3D
		var key := mat.resource_name
		if tint != Color.WHITE and not mat.emission_enabled:
			key += "#" + tint.to_html(false) + str(int(tint.b * 10.0))
			if not _mats.has(key):
				mat = mat.duplicate() as StandardMaterial3D
				mat.albedo_color = tint
				_mats[key] = mat
		if not _mats.has(key):
			_mats[key] = mat
		_tool(key).append_from(mesh, i, xf)
	if solid:
		for c in _kit[piece][1]:
			var cs := CollisionShape3D.new()
			cs.shape = c[0]
			_body(true).add_child(cs)
			cs.transform = xf * (c[1] as Transform3D)

## A kit piece that blocks the way: also known to top_at() and to the spawn points, which step round it.
func put(piece: String, x: float, y: float, yaw_deg: float = 0.0, z: float = 0.0, tint: Color = Color.WHITE, size: float = 1.0) -> void:
	kit(piece, x, y, yaw_deg, z, true, tint, size)
	var bb := (_kit[piece][0] as Mesh).get_aabb()
	var b := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)).scaled(Vector3.ONE * size), v(x, y, z)) * bb
	_solids.append([b.position.x, b.end.x, -b.end.z, -b.position.z, b.end.y, b.end.y, "y"])

## Coloured shape without a texture (containers, signs, trees). kind: "box", "tube", "ball".
func shape(kind: String, size: Vector3, x: float, y: float, z: float, col: Color, yaw_deg: float = 0.0, solid: bool = false, mat: String = "paint") -> void:
	var pm := GearKit._shape(kind, size)
	var b := Basis(Vector3.UP, deg_to_rad(yaw_deg)) * Basis.from_scale(size)
	var nb := b.inverse().transposed()
	var at := v(x, y, z + size.y * 0.5)
	var arr := pm.get_mesh_arrays()
	var st := _tool(mat)
	for i in arr[Mesh.ARRAY_INDEX]:
		st.set_color(col)
		st.set_normal((nb * (arr[Mesh.ARRAY_NORMAL][i] as Vector3)).normalized())
		st.set_uv(Vector2.ZERO)
		st.add_vertex(b * (arr[Mesh.ARRAY_VERTEX][i] as Vector3) + at)
	if solid:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		_body(true).add_child(cs)
		cs.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), at)
		_solids.append([x - size.x * 0.5, x + size.x * 0.5, y - size.z * 0.5, y + size.z * 0.5, z + size.y, z + size.y, "y"])

## How far behind the wall line a front stands, so that its face covers the wall.
const FRONT_AT := {"row_house_a": -0.06, "row_house_b": -0.06, "row_house_c": -0.06, "row_bookcase": -0.45, "tower_wall": -0.06, "tower_window": -0.06,
	"tower_door": -0.06, "tide_warehouse": 0.45, "tide_house_a": 0.0, "tide_house_b": 0.0}
const FRONT_SOLID := ["row_bookcase", "tide_house_a", "tide_house_b"]      # these stand out far enough to bump into

## A row of house fronts along a side wall (looks only; the wall behind it does the blocking).
func fronts(x: float, y0: float, y1: float, z: float = 0.0, pieces: Array = ["wall_plain", "shopfront_shut", "wall_plain", "shopfront_open"], skip: Array = []) -> void:
	var s := signf(x)
	var wide := 4.1
	for p in pieces:
		_need(p)
		wide = maxf(wide, (_kit[p][0] as Mesh).get_aabb().size.x - 0.3)
	var n := int((y1 - y0) / wide)
	var step := (y1 - y0) / maxf(n, 1)
	for i in n:
		var y := y0 + (i + 0.5) * step
		if skip.any(func(o: Array) -> bool: return absf(o[0] - y) < o[1] * 0.5 + wide * 0.5):
			continue
		var p: String = pieces[i % pieces.size()]
		kit(p, x + s * FRONT_AT.get(p, 0.30), y, -90.0 * s, z, FRONT_SOLID.has(p))

## The same shapes, lit from inside: windows, lanterns, clock faces.
func shine(kind: String, size: Vector3, x: float, y: float, z: float, col: Color, yaw_deg: float = 0.0) -> void:
	shape(kind, size, x, y, z, col * 1.25, yaw_deg, false, "paint_glow")

## Lanterns on a line between two points.
func lanterns(x0: float, y0: float, x1: float, y1: float, z: float, n: int, cols: Array) -> void:
	for i in n:
		var k := (i + 0.5) / n
		var sag := sin(k * PI) * 0.7
		shine("ball", Vector3(0.34, 0.42, 0.34), lerpf(x0, x1, k), lerpf(y0, y1, k), z - sag, cols[i % cols.size()])
	var parts := 8
	for i in parts:
		var a := Vector2(lerpf(x0, x1, float(i) / parts), lerpf(y0, y1, float(i) / parts))
		var b := Vector2(lerpf(x0, x1, float(i + 1) / parts), lerpf(y0, y1, float(i + 1) / parts))
		var mid := (a + b) * 0.5
		shape("box", Vector3(0.04, 0.04, a.distance_to(b)), mid.x, mid.y, z + 0.4 - sin((i + 0.5) / parts * PI) * 0.7, Color(0.08, 0.08, 0.1), rad_to_deg(atan2(-(b - a).x, (b - a).y)))

func sign_text(text: String, x: float, y: float, z: float, yaw_deg: float, col: Color, size: int = 96) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://assets/fonts/BorrowedTime-Display.ttf")
	l.font_size = size
	l.pixel_size = 0.0075
	l.outline_size = 18
	l.modulate = col
	l.outline_modulate = Color(0.02, 0.02, 0.05, 0.95)
	add_child(l)
	l.position = v(x, y, z)
	l.rotation.y = deg_to_rad(yaw_deg)

static var _grid_tex: ImageTexture

## Plain panel lines, so speed and distance can be read while the levels are grey.
static func _grid() -> ImageTexture:
	if _grid_tex == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
		for y in 64:
			for x in 64:
				var edge := x < 2 or y < 2
				var half := x == 32 or y == 32
				var g := 0.55 if edge else (0.86 if half else 1.0)
				img.set_pixel(x, y, Color(g, g, g))
		img.generate_mipmaps()
		_grid_tex = ImageTexture.create_from_image(img)
	return _grid_tex

func _finish() -> void:
	for z in _st:
		var mesh := ArrayMesh.new()
		for m in _st[z]:
			var st := _st[z][m] as SurfaceTool
			if m in ["env_paving", "env_facade", "env_props"]:
				st.generate_tangents()
			st.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, _mat(m))
		var mi := MeshInstance3D.new()
		mi.name = z
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

## A dark skyline round the level (no collision) with lit windows, and the Clock Tower ahead.
func _sky(y0: float, y1: float, tower_y: float, base: float) -> void:
	zone("zone_sky")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var y := y0
	while y < y1:
		for s in [-1.0, 1.0]:
			var x: float = s * rng.randf_range(24.0, 38.0)
			var w := rng.randf_range(6.0, 11.0)
			var h := rng.randf_range(4.0, 16.0)
			block(x - w * 0.5, x + w * 0.5, y, y + 9.0, base - 30.0, h, h, "env_facade", false, "y", false)
			for k in 4:
				var wz := rng.randf_range(-6.0, h - 1.0)
				var wy := y + rng.randf_range(1.0, 8.0)
				var fx: float = x - s * w * 0.5
				glow(minf(fx, fx - s * 0.1), maxf(fx, fx - s * 0.1), wy, wy + 0.9, wz, wz + 0.5)
		y += 13.0
	block(-7, 7, tower_y, tower_y + 14.0, base - 30.0, 34, 34, "env_facade", false, "y", false)
	glow(-4.5, 4.5, tower_y - 0.2, tower_y, 20, 29)

# ---------- Mission 2 "Interest Rates": rooftops ----------
func _build_mission2() -> void:
	palette = {"floor": Color(0.36, 0.40, 0.50), "wall": Color(0.26, 0.30, 0.42), "prop": Color(0.38, 0.42, 0.46), "glow": Color(0.15, 0.85, 1.0), "floor_tex": "concrete", "wall_tex": "panels"}
	zone("zone_start")
	floor_(-5, 5, -14, -6, 0)
	side_wall(-5, -14, -6, 0, 0)
	side_wall(5, -14, -6, 0, 0)
	end_wall(-14, 5.4, 0, false)
	zone("zone_a1")
	floor_(-11, 11, -6, 14, 0)
	kerb(-11, -6, 14, 0, 0)
	kerb(11, -6, 14, 0, 0)
	end_wall(-6, 11.4, 0)
	block(-11, -6.5, -3, 0, -1, 0, 1.2, "env_paving")          # ramp, then the deck
	box(-11, -6.5, 0, 12, -1, 1.2, "env_paving")
	cover(5, 1, 2.4, 1.0)
	cover(6.5, 8, 1.2, 1.2, 2.2)
	cover(0.5, 5.5, 2.0, 1.0)
	zone("zone_alley1")
	# three roofs, two 3 m gaps; a plank bridge beside each gap; a catch deck 2.5 m down with a ramp back up
	floor_(-5, 5, 14, 20, 0)
	floor_(-5, 5, 23, 29, 0.6)
	floor_(-5, 5, 32, 38, 1.2)
	for g in [[20.0, 0.0], [29.0, 0.6]]:
		var gy: float = g[0]
		var gz: float = g[1]
		block(-5, 5, gy, gy + 3, gz - DEEP - 0.6, gz - 2.5, gz - 2.5, "env_paving")
		block(3, 5, gy, gy + 3, gz - 2.6, gz, gz + 0.6, "env_paving")
		block(-2.5, 3, gy, gy + 3, gz - 2.6, gz - 2.5, gz, "env_paving", false, "x")
		glow(-5, 3, gy - 0.15, gy, gz, gz + 0.03)                # lit lips, so the gap is seen before it is felt
		glow(-5, 3, gy + 3, gy + 3.15, gz + 0.6, gz + 0.63)
	kerb(-5, 14, 38, 0, 1.2)
	kerb(5, 14, 38, 0, 1.2)
	end_wall(14, 11.4, 0)
	zone("zone_a2")
	floor_(-12, 12, 38, 60, 1.2)
	for s in [-1.0, 1.0]:
		block(minf(s * 8, s * 12), maxf(s * 8, s * 12), 40.5, 44.5, 0, 1.2, 2.6, "env_paving")
		box(minf(s * 8, s * 12), maxf(s * 8, s * 12), 44.5, 60, 0, 2.6, "env_paving")
		box(minf(s * 3, s * 8), maxf(s * 3, s * 8), 56, 60, 0, 2.6, "env_paving")
	side_wall(12, 38, 60, 1.2, 1.2, [[49, GATE_W, 2.6]], 5.4)
	kerb(-12, 38, 44.5, 1.2, 1.2)
	kerb(-12, 44.5, 60, 2.6, 2.6)
	end_wall(38, 12.4, 1.2)
	cover(-3.5, 48, 2.4, 2.4, 2.2)
	cover(3.5, 52, 2.4, 2.4, 2.2)
	cover(0, 43.5, 2.2, 0.9)
	_closet(12, 49, 4, 4, 2.6)
	zone("zone_alley2")
	floor_(-4, 4, 60, 63, 1.2)
	floor_(-4, 4, 63, 73, 1.2, 3.0)
	floor_(-4, 4, 73, 76, 3.0)
	side_wall(-4, 60, 76, 1.2, 3.0)
	side_wall(4, 60, 76, 1.2, 3.0)
	glow(-3.9, -3.8, 62, 74, 4.2, 6.6)
	end_wall(60, 12.4, 1.2, true, 5.4)
	zone("zone_a3")
	floor_(-12, 12, 76, 100, 3)
	kerb(-12, 76, 100, 3, 3)
	kerb(12, 76, 100, 3, 3)
	end_wall(76, 12.4, 3)
	for c in [[-7, 82], [7, 84], [-6.5, 91], [6.5, 93]]:
		cover(c[0], c[1], 1.0, 1.0, 2.2)
	zone("zone_alley3")
	floor_(-4, 4, 100, 112, 3)
	kerb(-4, 100, 112, 3, 3)
	kerb(4, 100, 112, 3, 3)
	end_wall(100, 12.4, 3)
	zone("zone_a4")
	floor_(-13, 13, 112, 138, 3)
	kerb(-13, 112, 138, 3, 3)
	kerb(13, 112, 138, 3, 3)
	end_wall(112, 13.4, 3)
	end_wall(138, 13.4, 3, false)
	glow(-10, 10, 137.7, 137.8, 4.2, 6.8)
	for c in [[-8, 119], [8, 119], [-8, 130], [8, 130]]:
		cover(c[0], c[1], 1.6, 1.6, 2.2)
	var gy2 := [-6.0, 14.0, 38.0, 60.0, 76.0, 100.0, 112.0]
	var gz2 := [0.0, 0.0, 1.2, 1.2, 3.0, 3.0, 3.0]
	for i in 7:
		gate(i + 1, gy2[i], gz2[i])
	arena(1, 22, -6, 14, 0)
	arena(2, 24, 38, 60, 1.2)
	arena(3, 24, 76, 100, 3)
	arena(4, 26, 112, 138, 3)
	spawns(1, [[-3, 10], [3, 11], [8.5, 4], [-3.5, 4], [8.5, 11], [-8.7, 9]])
	spawns(2, [[-5, 53], [5, 47], [0, 55], [-5, 45.5], [5.5, 56 - 1.5], [-10, 54], [10, 55]])
	spawns(3, [[-9, 88], [9, 88], [-4, 96], [4, 96], [0, 90], [-9.5, 96], [9.5, 96]])
	spawns(4, [[-10, 125], [10, 125], [-4, 132], [4, 132], [0, 128], [-10.5, 134], [10.5, 134], [0, 135.5]])
	mark("spawn_player", 0, -12)
	mark("mission_end", 0, 135)
	mark("relay_01", -8.7, 5)
	mark("relay_02", -9.8, 58)
	mark("relay_03", 0, 94)
	mark("timegate_01", 12.2, 49, 2.6, Vector3.ONE, PI / 2)
	mark("cache_01", 15, 49, 2.6)
	light("amber", 0, 12.5)
	light("cyan", -9, 5)
	light("magenta", 9, 2)
	light("amber", 0, 36.5)
	light("cyan", 0, 18)
	light("magenta", -9, 50)
	light("cyan", 9, 44)
	light("amber", 0, 58.5)
	light("magenta", 0, 68)
	light("cyan", -9, 85)
	light("magenta", 9, 90)
	light("amber", 0, 98.5)
	light("cyan", -9, 122)
	light("amber", 0, 134)
	_sky(-20, 150, 175, 0)

## Small room behind a time gate in the right (+x) or left (-x) wall.
func _closet(x: float, y: float, depth: float, width: float, z: float) -> void:
	var s := signf(x)
	var a := minf(x, x + s * depth)
	var b := maxf(x, x + s * depth)
	floor_(a, b, y - width * 0.5, y + width * 0.5, z)
	side_wall(x + s * depth, y - width * 0.5, y + width * 0.5, z, z)
	for e in [y - width * 0.5 - 0.4, y + width * 0.5]:
		box(a, b, e, e + 0.4, z - DEEP, z + WALL_H, "env_facade")
		box(a, b, e, e + 0.4, z + WALL_H, z + NET_H, "", true)

# ---------- Mission 3 "Repossession": tenements and impound yard ----------
func _build_mission3() -> void:
	palette = {"floor": Color(0.36, 0.38, 0.40), "wall": Color(0.34, 0.35, 0.38), "prop": Color(0.44, 0.38, 0.30), "glow": Color(1.0, 0.68, 0.25), "floor_tex": "concrete", "wall_tex": "concrete", "fronts": ["wall_plain", "wall_plain", "shopfront_shut"]}
	var ys := [-6.0, 16.0, 28.0, 50.0, 62.0, 86.0, 100.0]
	zone("zone_start")
	_flat_zone(10, -14, -6)
	end_wall(-14, 5.4, 0, false)
	zone("zone_a1")
	_flat_zone(22, -6, 16)
	end_wall(-6, 11.4, 0)
	cover(0, 5, 2.6, 2.6, 2.2)
	cover(-6.5, 1, 2.2, 1.0)
	cover(6.5, 10, 2.2, 1.0)
	zone("zone_alley1")
	_flat_zone(8, 16, 28)
	end_wall(16, 11.4, 0)
	cover(-2.8, 20, 1.6, 1.4)
	cover(2.8, 24, 1.6, 1.4)
	zone("zone_a2")
	_flat_zone(26, 28, 50)
	end_wall(28, 13.4, 0)
	cover(-10.5, 34, 3.0, 5.0, 2.2)
	cover(10.5, 34, 3.0, 5.0, 2.2)
	cover(0, 41, 3.0, 1.0)
	zone("zone_alley2")
	floor_(-4, 4, 50, 62, 0)
	side_wall(-4, 50, 62, 0, 0)
	side_wall(4, 50, 62, 0, 0, [[56, GATE_W]])
	end_wall(50, 13.4, 0)
	_closet(4, 56, 4, 4, 0)
	zone("zone_a3")
	_flat_zone(24, 62, 86)
	end_wall(62, 12.4, 0)
	for c in [[-7, 69], [7, 69], [-7, 79], [7, 79]]:
		cover(c[0], c[1], 3.0, 1.0, 2.2)
	zone("zone_alley3")
	_flat_zone(10, 86, 100)
	end_wall(86, 12.4, 0)
	cover(3.5, 93, 0.9, 0.9, 1.0)
	glow(4.85, 4.95, 91, 95, 1.8, 3.2)
	zone("zone_a4")
	_flat_zone(28, 100, 126)
	end_wall(100, 14.4, 0)
	end_wall(126, 14.4, 0, false)
	glow(-6, 6, 125.7, 125.8, 1.0, 3.4)
	for c in [[-10, 107], [10, 107], [-10, 119], [10, 119]]:
		cover(c[0], c[1], 2.0, 2.0)
	for i in 7:
		gate(i + 1, ys[i], 0)
	arena(1, 22, -6, 16, 0)
	arena(2, 26, 28, 50, 0)
	arena(3, 24, 62, 86, 0)
	arena(4, 28, 100, 126, 0)
	spawns(1, [[-7, 11], [7, 5], [-7, 6], [3, 13], [-3, 13], [8, 13]])
	spawns(2, [[-5, 45], [5, 45], [-6, 38], [6, 38], [0, 47], [-4, 48 - 0.5], [4, 47.5]])
	spawns(3, [[-9.5, 74], [9.5, 74], [-3, 82], [3, 82], [0, 76], [-9.5, 83], [9.5, 83]])
	spawns(4, [[-11, 113], [11, 113], [-5, 121], [5, 121], [0, 117], [-11, 123.5], [11, 123.5], [0, 123.5]])
	mark("spawn_player", 0, -12)
	mark("mission_end", 0, 123)
	mark("pod_01", -9, 46)
	mark("pod_02", 9, 46)
	mark("gauntlet_pickup", 3.5, 93, 1.0)
	mark("timegate_01", 4.2, 56, 0, Vector3.ONE, PI / 2)
	mark("cache_01", 7, 56, 0)
	for l in [["amber", 0, 14.5], ["cyan", -9, 0], ["amber", 9, 8], ["amber", 0, 26.5], ["cyan", -9, 32], ["cyan", 9, 40], ["amber", 0, 48.5],
			["magenta", 0, 56], ["cyan", -9, 70], ["magenta", 9, 78], ["amber", 0, 84.5], ["green", 3.5, 93], ["cyan", -11, 110], ["amber", 0, 122]]:
		light(l[0], l[1], l[2])
	_sky(-20, 130, 190, 0)

func _flat_zone(w: float, y0: float, y1: float) -> void:
	floor_(-w * 0.5, w * 0.5, y0, y1, 0)
	if palette.has("fronts"):
		for s in [-1.0, 1.0]:
			fronts(s * w * 0.5, y0, y1, 0.0, palette["fronts"])
			kit(palette.get("lamp", "lamp_post"), s * (w * 0.5 - 0.6), (y0 + y1) * 0.5, -90.0 * s, 0.0, false)
	side_wall(-w * 0.5, y0, y1, 0, 0)
	side_wall(w * 0.5, y0, y1, 0, 0)

# ---------- Mission 4 "Foreclosure": the city breaks ----------
func _build_mission4() -> void:
	palette = {"floor": Color(0.36, 0.33, 0.40), "wall": Color(0.36, 0.25, 0.34), "prop": Color(0.40, 0.34, 0.36), "glow": Color(1.0, 0.18, 0.7), "floor_tex": "asphalt", "fronts": ["shopfront_shut", "wall_plain", "shopfront_open"]}
	zone("zone_start")
	_flat_zone(10, -14, -6)
	end_wall(-14, 5.4, 0, false)
	zone("zone_a1")
	_flat_zone(24, -6, 18)
	end_wall(-6, 12.4, 0)
	cover(1.5, 6, 7.0, 1.2)
	cover(-7, 11, 1.6, 1.6, 2.2)
	cover(7.5, 0, 1.6, 1.6, 2.2)
	zone("zone_alley1")
	_flat_zone(8, 18, 30)
	end_wall(18, 12.4, 0)
	zone("zone_a2")
	_flat_zone(24, 30, 52)
	end_wall(30, 12.4, 0)
	zone("zone_alley2")
	_flat_zone(8, 52, 64)
	end_wall(52, 12.4, 0)
	zone("zone_a3")
	floor_(-13, 13, 64, 86, 0)
	side_wall(-13, 64, 86, 0, 0, [[72, GATE_W]])
	side_wall(13, 64, 86, 0, 0, [[70, GATE_W], [78, GATE_W]])
	end_wall(64, 13.4, 0)
	_closet(-13, 72, 3, 5, 0)
	_closet(13, 74, 3, 14, 0)
	cover(-4, 73, 2.0, 2.0, 2.2)
	cover(4, 78, 2.0, 2.0, 2.2)
	zone("zone_alley3")
	floor_(-4, 4, 86, 98, 0)
	side_wall(-4, 86, 98, 0, 0, [[92, GATE_W]])
	side_wall(4, 86, 98, 0, 0)
	end_wall(86, 13.4, 0)
	_closet(-4, 92, 4, 4, 0)
	zone("zone_a4")
	floor_(-11, -4, 98, 122, 0)
	floor_(4, 11, 98, 122, 0)
	floor_(-4, 4, 98, 102, 0)
	floor_(-4, 4, 118, 122, 0)
	floor_(-4, 4, 102, 118, -1.2)
	for s in [-1.0, 1.0]:
		var a := minf(s * 2, s * 4)
		var b := maxf(s * 2, s * 4)
		block(a, b, 102, 105.5, -1.4, 0, -1.2, "env_paving")
		block(a, b, 114.5, 118, -1.4, -1.2, 0, "env_paving")
	side_wall(-11, 98, 122, 0, 0)
	side_wall(11, 98, 122, 0, 0)
	end_wall(98, 11.4, 0)
	cover(-7.5, 110, 1.4, 2.0)
	cover(7.5, 110, 1.4, 2.0)
	zone("zone_alley4")
	_flat_zone(8, 122, 134)
	end_wall(122, 11.4, 0)
	zone("zone_a5")
	_flat_zone(28, 134, 162)
	end_wall(134, 14.4, 0)
	end_wall(162, 14.4, 0, false)
	glow(-4, 4, 161.6, 161.7, 5, 9)
	var ys := [-6.0, 18.0, 30.0, 52.0, 64.0, 86.0, 98.0, 122.0, 134.0]
	for i in 9:
		gate(i + 1, ys[i], 0)
	arena(1, 24, -6, 18, 0)
	arena(2, 24, 30, 52, 0)
	arena(3, 26, 64, 86, 0)
	arena(4, 22, 98, 122, 0)
	arena(5, 28, 134, 162, 0)
	spawns(1, [[-8, 5], [8, 9], [-4, 14], [4, 14], [0, 11], [-9, 15], [9, 15]])
	spawns(2, [[-9, 40], [9, 40], [-3, 48], [3, 48], [0, 43], [-9.5, 49], [9.5, 49]])
	spawns(3, [[-9, 78], [9, 74], [-3, 82], [3, 83], [0, 76], [-10, 83], [10, 83]])
	spawns(4, [[-8, 106], [8, 106], [-8, 116], [8, 116], [0, 108], [0, 112], [0, 115.5]])
	spawns(5, [[-11, 142], [11, 142], [-11, 154], [11, 154], [-5, 157], [5, 157], [0, 159], [0, 148]])
	mark("spawn_player", 0, -12)
	mark("mission_end", 0, 160)
	mark("breakwall_01", -13.2, 72, 0, Vector3.ONE, PI / 2)
	mark("breakwall_02", 13.2, 78, 0, Vector3.ONE, PI / 2)
	mark("breakwall_03", 13.2, 70, 0, Vector3.ONE, PI / 2)
	mark("cache_01", -15, 72, 0)
	mark("timegate_01", -4.2, 92, 0, Vector3.ONE, PI / 2)
	mark("cache_02", -7, 92, 0)
	# moving walls: [start x, y, yaw, open x, y]; in both places at least 4 m stays free
	var walls := [[-6, 36.5, 0.0, -9, 36.5], [6, 36.5, 0.0, 1.5, 36.5], [-6, 45.5, 0.0, -1.5, 45.5], [6, 45.5, 0.0, 9, 45.5],
		[-8, 139, 0.0, -3.5, 139], [8, 139, 0.0, 3.5 + 7.0, 139]]
	for i in walls.size():
		var w: Array = walls[i]
		var wall := _mover("shift_wall_%02d" % (i + 1), Vector3(6, 3, 0.6), v(w[0], w[1], 0), "shift", true)
		_seams(wall, Vector3(6, 3, 0.6))
		mark("shift_wall_%02d_open" % (i + 1), w[3], w[4], 0)
	for l in [["magenta", -9, 4], ["cyan", 9, 8], ["amber", 0, 16.5], ["magenta", 0, 24], ["cyan", -9, 42], ["amber", 0, 50.5], ["magenta", -10, 76],
			["cyan", 10, 80], ["amber", 0, 84.5], ["magenta", -9, 108], ["amber", 0, 120.5], ["magenta", -11, 146], ["cyan", 11, 150], ["amber", 0, 159]]:
		light(l[0], l[1], l[2])
	_sky(-20, 165, 200, 0)

# ---------- Mission 5: the street, the lift, the Clock Tower (Art Pack 4b) ----------
const TOWER := "res://assets/models/clock_tower/bs3d_arena_clock_tower.glb"
const TOWER_Y := 60.0

func _build_mission5() -> void:
	palette = {"floor": Color(0.34, 0.33, 0.36), "wall": Color(0.30, 0.27, 0.32), "prop": Color(0.42, 0.36, 0.30), "glow": Color(1.0, 0.75, 0.3), "fronts": ["wall_plain"]}
	zone("zone_start")
	floor_(-6, 6, -20, 0, 0)
	side_wall(-6, -20, 0, 0, 0)
	side_wall(6, -20, 0, 0, 0)
	end_wall(-20, 6.4, 0, false)
	end_wall(0, 6.4, 0, true, 9.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 60:
		var s := -1.0 if i % 2 == 0 else 1.0
		var y := rng.randf_range(-19, -1)
		var z := rng.randf_range(1.0, 3.8)
		glow(minf(s * 5.95, s * 5.99), maxf(s * 5.95, s * 5.99), y, y + 0.18, z, z + 0.1)
	# the lift: an 8 x 8 m platform in a shaft whose walls the ride scrolls past (LiftRide)
	floor_(-4, 4, 0, 8, 0)
	side_wall(-4, 0, 8, 0, 0, [], 9.0)
	side_wall(4, 0, 8, 0, 0, [], 9.0)
	end_wall(8, 4.4, 0, false, 9.0)
	mark("lift_centre", 0, 4, 0)
	zone("zone_a1")
	_tower()
	gate(1, 0, 0)
	mark("arena_01_zone", 0, TOWER_Y, 1.5, Vector3(12, 1.5, 12))
	mark("spawn_player", 0, -18, 0)
	mark("respawn_01", 0, TOWER_Y - 9.5, 0)
	mark("mission_end", 0, TOWER_Y + 9.5, 0)
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		mark("spawn_a1_%02d" % (k + 1), sin(a) * 9.5, TOWER_Y + cos(a) * 9.5, 0)
	light("cyan", -4, -14)
	light("amber", 0, -2)
	light("amber", 0, 4, 5.0)
	for k in 6:
		var a := TAU * k / 6.0
		light("amber" if k % 2 == 0 else "cyan", sin(a) * 9.0, TOWER_Y + cos(a) * 9.0, 4.0)
	_sky(-26, 12, 26, 0)

## The tower room: its fixed pieces become one mesh (few draw calls); gears and clock hands stay separate and turn.
func _tower() -> void:
	var src := (load(TOWER) as PackedScene).instantiate() as Node3D
	var at := v(0, TOWER_Y, 0)
	var tools: Dictionary = {}
	var bodies: Dictionary = {}
	for b in ["tower_solid", "props_tower_safety"]:      # "props_": the camera ignores the invisible wall
		bodies[b] = StaticBody3D.new()
		bodies[b].name = b
		add_child(bodies[b])
		bodies[b].position = at
	for n in src.find_children("*", "", true, false):
		var xf := Transform3D.IDENTITY
		var up: Node = n
		var props := false
		while up != src and up is Node3D:
			xf = (up as Node3D).transform * xf
			props = props or String(up.name).begins_with("props_")
			up = up.get_parent()
		if n is CollisionShape3D:
			var c := (n as CollisionShape3D).duplicate() as CollisionShape3D
			bodies["props_tower_safety" if props else "tower_solid"].add_child(c)
			c.transform = xf
		elif n is MeshInstance3D:
			var turns: bool = String(n.name).begins_with("gear_") or String(n.name).begins_with("clock_hand_")
			if turns:
				var g := (n as MeshInstance3D).duplicate() as MeshInstance3D
				add_child(g)
				g.transform = Transform3D(Basis.IDENTITY, at) * xf
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_turning.append(g)
				continue
			var mesh := (n as MeshInstance3D).mesh
			for i in mesh.get_surface_count():
				var m := mesh.surface_get_material(i)
				if not tools.has(m.resource_name):
					var nt := SurfaceTool.new()
					tools[m.resource_name] = [nt, m]
				(tools[m.resource_name][0] as SurfaceTool).append_from(mesh, i, Transform3D(Basis.IDENTITY, at) * xf)
	var am := ArrayMesh.new()
	for k in tools:
		(tools[k][0] as SurfaceTool).commit(am)
		am.surface_set_material(am.get_surface_count() - 1, tools[k][1])
	var mi := MeshInstance3D.new()
	mi.name = "zone_a1"
	mi.mesh = am
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	src.free()
	var plate := clock_surround()
	add_child(plate)
	plate.position += at

## The wall right round the great clock: the model leaves gaps there that show the city.
static func clock_surround() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	const N := 48
	for i in N:
		var a := TAU * i / N
		var b := TAU * (i + 1) / N
		var p := [Vector3(cos(a), sin(a), 0), Vector3(cos(b), sin(b), 0)]
		for q in [p[0] * 4.2, p[0] * 8.5, p[1] * 8.5, p[0] * 4.2, p[1] * 8.5, p[1] * 4.2]:
			st.add_vertex(q)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.20, 0.13, 0.12)
	m.roughness = 0.85
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	var mi := MeshInstance3D.new()
	mi.name = "clock_surround"
	mi.mesh = st.commit()
	mi.position = Vector3(0, 13.0, -13.3)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

var _turning: Array[MeshInstance3D] = []

## Scenery that slides past (the ferry) or turns (gears): [node, metres per second along +Z, wrap length, spin per second]
var movers: Array = []

func _process(delta: float) -> void:
	for m in movers:
		var n := m[0] as Node3D
		if m[1] != 0.0:
			n.position.z = fposmod(n.position.z + m[1] * delta * TimeDebt.world_scale, m[2]) - m[2] * 0.5
		if m[3] != 0.0:
			n.rotate_object_local(Vector3.UP, m[3] * delta * TimeDebt.world_scale)
	for i in _turning.size():
		var g := _turning[i]
		var sz := g.mesh.get_aabb().size          # a gear turns round its thin side
		var axis := Vector3.RIGHT if sz.x <= sz.y and sz.x <= sz.z else (Vector3.UP if sz.y <= sz.z else Vector3.BACK)
		var speed := (0.25 if i % 2 == 0 else -0.25) if String(g.name).begins_with("gear_") else (-0.10 if String(g.name).ends_with("_m") else -0.01)
		g.rotate_object_local(axis, speed * delta * TimeDebt.world_scale)

# ---------- Overtime: the fighting pit ----------
func _build_overtime() -> void:
	palette = {"floor": Color(0.40, 0.34, 0.30), "wall": Color(0.30, 0.26, 0.30), "prop": Color(0.42, 0.36, 0.30), "glow": Color(1.0, 0.35, 0.6), "wall_tex": "panels"}
	zone("zone_start")
	_flat_zone(8, -8, 0)
	end_wall(-8, 4.4, 0, false)
	zone("zone_a1")
	floor_(-13, 13, 0, 26, 0)
	end_wall(0, 13.4, 0)
	# a 26 m ring: 24 wall pieces, open where the gate is
	for k in 24:
		var a := TAU * (k + 0.5) / 24.0
		if absf(wrapf(a - PI, -PI, PI)) < 0.2:
			continue
		var c := Vector2(sin(a), cos(a))
		var t := Vector2(c.y, -c.x) * 1.75
		var p0 := c * 12.8 + Vector2(0, 13)
		var p1 := c * 13.4 + Vector2(0, 13)
		var foot: Array[Vector2] = [p0 - t, p0 + t, p1 + t, p1 - t]
		var pts: Array[Vector3] = []
		var net: Array[Vector3] = []
		for f in foot:
			pts.append(v(f.x, f.y, 0))
			net.append(v(f.x, f.y, WALL_H))
		for f in foot:
			pts.append(v(f.x, f.y, WALL_H))
			net.append(v(f.x, f.y, NET_H))
		hexa(pts, "env_facade", false)
		hexa(net, "", true)
	for k in 12:
		var a := TAU * k / 12.0
		var c := Vector2(sin(a), cos(a)) * 11.6 + Vector2(0, 13)
		glow(c.x - 0.25, c.x + 0.25, c.y - 0.25, c.y + 0.25, 0.0, 0.02)
	cover(-6.5, 13, 2.2, 1.0)
	cover(6.5, 13, 2.2, 1.0)
	box(-3, 3, 25.5, 25.6, 5, 7, "env_facade", true)
	gate(1, 0, 0)
	mark("arena_01_zone", 0, 13, 1.5, Vector3(11, 1.5, 11))
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		mark("spawn_a1_%02d" % (k + 1), sin(a) * 9.0, 13 + cos(a) * 9.0, 0)
	mark("spawn_player", 0, -6, 0)
	mark("mission_end", 0, -3, 0)
	mark("overtime_display", 0, 25.4, 6)
	for l in [["amber", 0, 3], ["magenta", -9, 13], ["cyan", 9, 13], ["amber", 0, 23], ["magenta", 7, 21], ["cyan", -7, 21], ["cyan", 7, 5], ["magenta", -7, 5]]:
		light(l[0], l[1], l[2])
	_sky(-14, 40, 60, 0)
