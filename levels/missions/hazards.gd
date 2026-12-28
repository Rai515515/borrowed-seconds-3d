class_name Hazards
extends Node
## Things in the room that are nobody's fault. From markers: tide_NN (the sea comes in: stand on something) and belt_NN
## (a conveyor that carries whoever stands on it). Child of MissionController.
const CALM_S := 9.0
const WARN_S := 2.2
const FLOOD_S := 3.4
const FLOOD_H := 0.55
const WET_EVERY := 0.9
const BELT_SPEED := 2.8
const GLITCH_RADIUS := 3.0
const WET: MoveData = preload("res://data/enemies/hazard_tide.tres")
var mc: MissionController
var tides: Array = []          # {marker, mesh, arena}
var belts: Array = []          # {marker, dir, strips}
var phase: StringName = &"calm"
var t: float = 0.0
var soaked: int = 0
var _wet_t: float = 0.0
var glitch_ring: MeshInstance3D
var glitch_mat: StandardMaterial3D
var glitch_arena := -1
var glitch_active := false
var glitch_pulse := 0.0

func setup(controller: MissionController) -> void:
	mc = controller
	for n in mc.level.get_children():
		var id := String(n.name)
		if id.begins_with("tide_"):
			tides.append({"at": n, "mesh": _water(n), "arena": int(id.trim_prefix("tide_")) - 1})
		elif id.begins_with("belt_"):
			belts.append(_belt(n))

func _water(at: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(at.scale.x * 2.0, at.scale.z * 2.0)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.1, 0.55, 0.62, 0.5)
	m.roughness = 0.08
	m.metallic = 0.4
	m.emission_enabled = true
	m.emission = Color(0.0, 0.35, 0.42)
	pm.material = m
	mi.mesh = pm
	mc.level.add_child(mi)
	mi.global_position = Vector3(at.global_position.x, at.global_position.y - 0.2, at.global_position.z)
	return mi

func _belt(at: Node3D) -> Dictionary:
	var hx := at.scale.x
	var hz := at.scale.z
	var root := Node3D.new()
	mc.level.add_child(root)
	root.global_position = at.global_position + Vector3(0, 0.02, 0)
	var dir := Vector3(0, 0, -1).rotated(Vector3.UP, at.rotation.y)
	var along := hz if absf(dir.z) > 0.5 else hx
	var across := hx if absf(dir.z) > 0.5 else hz
	root.rotation.y = atan2(-dir.x, -dir.z)
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(across * 2.0, 0.04, along * 2.0)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.10, 0.10, 0.12)
	m.roughness = 0.5
	bm.material = m
	base.mesh = bm
	root.add_child(base)
	var strips: Array = []
	var sm := BoxMesh.new()
	sm.size = Vector3(across * 1.7, 0.03, 0.22)
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.5, 0.3, 0.08)
	g.emission_enabled = true
	g.emission = Color(1.0, 0.6, 0.15)
	g.emission_energy_multiplier = 0.9
	sm.material = g
	var st := SurfaceTool.new()      # all chevrons in one mesh that slides by one gap and jumps back
	for i in int(along) - 1:
		st.append_from(sm, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.025, -along + 2.0 + i * 2.0)))
	var s := MeshInstance3D.new()
	s.mesh = st.commit()
	s.material_override = g
	root.add_child(s)
	strips.append(s)
	return {"c": at.global_position, "hx": hx, "hz": hz, "dir": dir, "strips": strips, "len": along}

func _physics_process(delta: float) -> void:
	if mc == null or mc.player == null:
		return
	var dt := delta * TimeDebt.world_scale
	_update_glitch(delta)
	for b in belts:
		for s in b["strips"]:
			(s as Node3D).position.z = wrapf((s as Node3D).position.z - BELT_SPEED * dt, -1.0, 1.0)
		_carry(mc.player, b, delta)
		for e in mc.spawner.alive:
			if is_instance_valid(e) and not e is Pinger:
				_carry(e, b, dt)
	if not tides.is_empty():
		_tide(dt)

func _update_glitch(delta: float) -> void:
	var a := mc.current_arena
	var should_show := TimeDebt.debt >= TimeDebt.PURPLE_AT and mc.state == &"arena" and a >= 0 and a < mc.zones.size()
	if not should_show:
		if glitch_active:
			glitch_active = false
			TimeDebt.clear_glitch_zone()
			glitch_ring.hide()
		return
	if not glitch_active or glitch_arena != a:
		glitch_arena = a
		var zone := mc.zones[a]
		var half := ((zone.get_child(0) as CollisionShape3D).shape as BoxShape3D).size * 0.5
		var radius := minf(GLITCH_RADIUS, minf(half.x, half.z) * 0.5)
		var centre := zone.global_position
		centre.y = mc.floor_y(centre + Vector3.UP * 2.0)
		if glitch_ring == null:
			_make_glitch_ring()
		glitch_ring.global_position = centre + Vector3.UP * 0.07
		glitch_ring.scale = Vector3(radius, 1.0, radius)
		TimeDebt.set_glitch_zone(centre, radius)
		glitch_ring.show()
		glitch_active = true
		glitch_pulse = 0.0
		mc.hud.show_banner("DEBT GLITCH - ENEMIES FASTER HERE", 1.8)
	glitch_pulse += delta
	glitch_mat.albedo_color.a = 0.58 + 0.12 * sin(glitch_pulse * TAU)

func _make_glitch_ring() -> void:
	glitch_ring = MeshInstance3D.new()
	glitch_ring.name = "DebtGlitch"
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 40:
		var a := TAU * float(i) / 40.0
		var b := TAU * float(i + 1) / 40.0
		var v := Vector3(cos(a), 0.0, sin(a))
		var w := Vector3(cos(b), 0.0, sin(b))
		for q in [v * 0.92, v, w, v * 0.92, w, w * 0.92]:
			mesh.surface_add_vertex(q)
	mesh.surface_end()
	glitch_mat = StandardMaterial3D.new()
	glitch_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glitch_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glitch_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	glitch_mat.albedo_color = Color(0.95, 0.27, 0.88, 0.7)
	glitch_ring.mesh = mesh
	glitch_ring.material_override = glitch_mat
	glitch_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mc.level.add_child(glitch_ring)
	glitch_ring.hide()

func _exit_tree() -> void:
	if glitch_active and is_instance_valid(TimeDebt):
		TimeDebt.clear_glitch_zone()

func _carry(body: CharacterBody3D, b: Dictionary, d: float) -> void:
	var o := body.global_position - (b["c"] as Vector3)
	if body.is_on_floor() and absf(o.x) <= b["hx"] and absf(o.z) <= b["hz"] and absf(o.y) < 0.4:
		body.move_and_collide((b["dir"] as Vector3) * BELT_SPEED * d)

func _tide(dt: float) -> void:
	var here: Dictionary = {}
	for x in tides:
		if x["arena"] == mc.current_arena and mc.state == &"arena":
			here = x
	if here.is_empty():
		phase = &"calm"
		t = 0.0
		for x in tides:
			_level(x, 0.0, dt)
		return
	t += dt
	var limit := {&"calm": CALM_S, &"warn": WARN_S, &"flood": FLOOD_S}[phase] as float
	if t >= limit:
		t = 0.0
		phase = {&"calm": &"warn", &"warn": &"flood", &"flood": &"calm"}[phase]
		if phase == &"warn":
			mc.hud.show_banner("THE TIDE - GET UP HIGH", 1.8)
			Sfx.play(get_tree().current_scene, "tele_heavy")
			mc.story.say("tide")
		elif phase == &"flood":
			Sfx.play(get_tree().current_scene, "rush", Vector3.INF, 2.0)
		Sfx.ground = "water" if phase == &"flood" else "stone"
	_level(here, 1.0 if phase == &"flood" else (0.25 if phase == &"warn" else 0.0), dt)
	_wet_t -= dt
	if phase == &"flood" and t > 0.5 and _wet_t <= 0.0:
		var p := mc.player
		if p.global_position.y - (here["at"] as Node3D).global_position.y < FLOOD_H - 0.05 and p.state_name != &"dead":
			_wet_t = WET_EVERY
			var i := HitInfo.new()
			i.damage = WET.damage
			i.hitstop_s = 0.0
			i.move_id = WET.id
			i.no_flinch = true
			if p.receive_hit(i):
				soaked += 1

func _level(x: Dictionary, k: float, dt: float) -> void:
	var mi := x["mesh"] as MeshInstance3D
	var want: float = (x["at"] as Node3D).global_position.y + lerpf(-0.2, FLOOD_H, k)
	mi.global_position.y = move_toward(mi.global_position.y, want, 1.2 * dt)
	mi.visible = mi.global_position.y > (x["at"] as Node3D).global_position.y
