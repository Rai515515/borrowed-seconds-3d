class_name GearKit
extends RefCounted
## Stand-in outfits: simple shapes hung on the bones of an existing figure, so every new enemy, boss and townsperson has
## its own outline today. When Duet's model arrives as assets/models/<id>/bs3d_<kind>_<id>.glb it is used by itself and
## the outfit is skipped (see own_model()). Parts on one bone become one mesh: at most two draw calls per bone.
## part = [bone, shape, size, offset, colour, glow?, rotation in degrees]
const HEAD := "DEF-head"
const CHEST := "DEF-spine.003"
const HIPS := "DEF-hips"
const HAND_R := "DEF-hand.R"
const HAND_L := "DEF-hand.L"
const ARM_R := "DEF-forearm.R"
const ARM_L := "DEF-forearm.L"

static func own_model(id: String, kind: String = "enemy") -> PackedScene:
	var path := "res://assets/models/%s/bs3d_%s_%s.glb" % [id if kind != "npc" else "npc_" + id, kind, id]
	return load(path) as PackedScene if ResourceLoader.exists(path) else null

const SETS := {
	"deckhand": [
		[HEAD, "ball", Vector3(0.42, 0.40, 0.42), Vector3(0, 0.10, 0.02), Color(0.42, 0.62, 0.55), false],
		[HEAD, "box", Vector3(0.24, 0.12, 0.06), Vector3(0, 0.12, 0.21), Color(1.0, 0.65, 0.2), true],
		[CHEST, "ball", Vector3(0.95, 0.62, 0.62), Vector3(0, 0.10, -0.02), Color(0.25, 0.48, 0.43), false],
		[ARM_L, "tube", Vector3(0.30, 0.34, 0.30), Vector3(0, 0.12, 0), Color(0.45, 0.28, 0.18), false],
		[HAND_R, "box", Vector3(0.44, 0.22, 0.44), Vector3(0, 0.16, 0), Color(0.40, 0.42, 0.44), false],
		[HAND_R, "box", Vector3(0.46, 0.04, 0.46), Vector3(0, 0.28, 0), Color(1.0, 0.6, 0.2), true]],
	"harpooner": [
		[HEAD, "tube", Vector3(0.62, 0.05, 0.62), Vector3(0, 0.20, 0), Color(0.80, 0.64, 0.16), false],
		[HEAD, "tube", Vector3(0.30, 0.18, 0.30), Vector3(0, 0.29, 0), Color(0.80, 0.64, 0.16), false],
		[HIPS, "tube", Vector3(0.58, 0.62, 0.50), Vector3(0, -0.30, 0), Color(0.78, 0.62, 0.15), false],
		[CHEST, "tube", Vector3(0.36, 0.14, 0.36), Vector3(0, 0.08, -0.24), Color(0.30, 0.32, 0.36), false, Vector3(90, 0, 0)],
		[ARM_R, "tube", Vector3(0.11, 1.10, 0.11), Vector3(0, 0.45, 0), Color(0.30, 0.32, 0.36), false],
		[ARM_R, "box", Vector3(0.16, 0.10, 0.16), Vector3(0, 1.02, 0), Color(0.2, 0.95, 1.0), true]],
	"ticker": [
		[CHEST, "ball", Vector3(1.05, 1.05, 1.05), Vector3(0, -0.05, 0.02), Color(0.88, 0.82, 0.70), false],
		[CHEST, "tube", Vector3(0.70, 0.06, 0.70), Vector3(0, -0.05, 0.52), Color(1.0, 0.25, 0.15), true, Vector3(90, 0, 0)],
		[CHEST, "ball", Vector3(0.34, 0.26, 0.34), Vector3(0.30, 0.50, 0), Color(0.75, 0.58, 0.25), false],
		[CHEST, "ball", Vector3(0.34, 0.26, 0.34), Vector3(-0.30, 0.50, 0), Color(0.75, 0.58, 0.25), false]],
	"mender": [
		[HEAD, "tube", Vector3(0.56, 0.08, 0.56), Vector3(0, 0.14, 0.14), Color(0.86, 0.88, 0.90), false, Vector3(90, 0, 0)],
		[HEAD, "tube", Vector3(0.42, 0.04, 0.42), Vector3(0, 0.14, 0.19), Color(0.25, 1.0, 0.6), true, Vector3(90, 0, 0)],
		[HIPS, "tube", Vector3(0.62, 0.70, 0.52), Vector3(0, -0.32, 0), Color(0.86, 0.88, 0.90), false],
		[CHEST, "box", Vector3(0.05, 0.85, 0.05), Vector3(0.34, 0.35, -0.22), Color(0.55, 0.60, 0.62), false, Vector3(0, 0, -28)],
		[CHEST, "box", Vector3(0.05, 0.85, 0.05), Vector3(-0.34, 0.35, -0.22), Color(0.55, 0.60, 0.62), false, Vector3(0, 0, 28)],
		[HIPS, "ball", Vector3(0.20, 0.20, 0.20), Vector3(0.26, 0.05, 0.12), Color(0.25, 1.0, 0.6), true]],
	"skipper": [
		[HEAD, "ball", Vector3(0.28, 0.40, 0.30), Vector3(0, 0.12, 0.03), Color(0.16, 0.13, 0.26), false],
		[HEAD, "box", Vector3(0.035, 0.30, 0.03), Vector3(0, 0.12, 0.185), Color(0.75, 0.45, 1.0), true],
		[HIPS, "box", Vector3(0.16, 0.85, 0.05), Vector3(0.14, -0.42, -0.18), Color(0.34, 0.27, 0.55), false, Vector3(8, 0, 6)],
		[HIPS, "box", Vector3(0.16, 0.85, 0.05), Vector3(-0.14, -0.42, -0.18), Color(0.34, 0.27, 0.55), false, Vector3(8, 0, -6)],
		[CHEST, "box", Vector3(0.62, 0.05, 0.42), Vector3(0, 0.02, 0), Color(0.75, 0.45, 1.0), true]],
	"lancer": [
		[HEAD, "tube", Vector3(0.30, 0.44, 0.30), Vector3(0, 0.18, 0), Color(0.88, 0.82, 0.68), false],
		[HEAD, "box", Vector3(0.04, 0.42, 0.10), Vector3(0, 0.55, -0.03), Color(1.0, 0.78, 0.3), true],
		[CHEST, "box", Vector3(0.78, 0.16, 0.44), Vector3(0, 0.16, 0), Color(0.88, 0.82, 0.68), false],
		[CHEST, "box", Vector3(0.56, 0.60, 0.05), Vector3(0, -0.16, -0.22), Color(0.40, 0.10, 0.14), false],
		[HAND_R, "box", Vector3(0.06, 0.06, 1.90), Vector3(0, 0.08, 0.55), Color(0.80, 0.72, 0.52), false],
		[HAND_R, "box", Vector3(0.12, 0.04, 0.44), Vector3(0, 0.08, 1.68), Color(1.0, 0.78, 0.3), true]],
	"harbourmaster": [
		[HEAD, "tube", Vector3(0.46, 0.14, 0.46), Vector3(0, 0.26, 0), Color(0.18, 0.28, 0.42), false],
		[HEAD, "box", Vector3(0.36, 0.03, 0.22), Vector3(0, 0.19, 0.22), Color(0.08, 0.10, 0.14), false],
		[HEAD, "box", Vector3(0.40, 0.08, 0.10), Vector3(0, 0.03, 0.17), Color(0.85, 0.86, 0.84), false],
		[CHEST, "ball", Vector3(0.92, 0.80, 0.80), Vector3(0, -0.02, 0.06), Color(0.18, 0.29, 0.42), false],
		[CHEST, "tube", Vector3(0.20, 0.60, 0.20), Vector3(0.38, 0.40, -0.12), Color(0.55, 0.20, 0.14), false],
		[CHEST, "tube", Vector3(0.22, 0.06, 0.22), Vector3(0.38, 0.70, -0.12), Color(1.0, 0.6, 0.2), true],
		[HAND_R, "box", Vector3(0.09, 0.09, 1.00), Vector3(0, 0.08, 0.40), Color(0.32, 0.34, 0.38), false],
		[HAND_R, "box", Vector3(0.90, 0.09, 0.14), Vector3(0, 0.08, 0.86), Color(0.32, 0.34, 0.38), false],
		[HAND_R, "box", Vector3(0.92, 0.05, 0.05), Vector3(0, 0.08, 0.96), Color(1.0, 0.65, 0.2), true]],
	"foreman": [
		[HEAD, "box", Vector3(0.44, 0.40, 0.34), Vector3(0, 0.12, 0), Color(0.56, 0.18, 0.14), false],
		[HEAD, "tube", Vector3(0.32, 0.05, 0.32), Vector3(0, 0.14, 0.18), Color(1.0, 0.45, 0.15), true, Vector3(90, 0, 0)],
		[CHEST, "tube", Vector3(0.90, 0.30, 0.90), Vector3(0, 0.06, 0), Color(0.66, 0.48, 0.22), false],
		[CHEST, "tube", Vector3(0.12, 0.70, 0.12), Vector3(0.24, 0.42, -0.34), Color(0.50, 0.52, 0.55), false],
		[CHEST, "tube", Vector3(0.12, 0.70, 0.12), Vector3(-0.24, 0.42, -0.34), Color(0.50, 0.52, 0.55), false],
		[HAND_R, "box", Vector3(0.50, 0.40, 0.50), Vector3(0, 0.22, 0), Color(0.42, 0.42, 0.46), false],
		[HAND_R, "box", Vector3(0.52, 0.05, 0.52), Vector3(0, 0.42, 0), Color(1.0, 0.45, 0.15), true],
		[HAND_L, "box", Vector3(0.10, 0.44, 0.16), Vector3(0.12, 0.22, 0), Color(0.42, 0.42, 0.46), false],
		[HAND_L, "box", Vector3(0.10, 0.44, 0.16), Vector3(-0.12, 0.22, 0), Color(0.42, 0.42, 0.46), false]],
	"echo": [
		[HEAD, "ball", Vector3(0.27, 0.33, 0.16), Vector3(0, 0.09, 0.10), Color(0.92, 0.72, 0.30), false],
		[HEAD, "box", Vector3(0.20, 0.025, 0.02), Vector3(0, 0.12, 0.185), Color(1.0, 0.85, 0.4), true]],
	# the Regent's mask and cowl: a clock with no hands where a face should be
	"regent": [
		[HEAD, "ball", Vector3(0.40, 0.46, 0.44), Vector3(0, 0.10, -0.045), Color(0.20, 0.05, 0.07), false],
		[HEAD, "ball", Vector3(0.31, 0.40, 0.30), Vector3(0, 0.08, 0.045), Color(0.10, 0.09, 0.11), false],
		[HEAD, "tube", Vector3(0.36, 0.03, 0.36), Vector3(0, 0.105, 0.185), Color(0.70, 0.54, 0.24), false, Vector3(90, 0, 0)],
		[HEAD, "tube", Vector3(0.32, 0.03, 0.32), Vector3(0, 0.105, 0.195), Color(0.86, 0.82, 0.72), false, Vector3(90, 0, 0)],
		[HEAD, "box", Vector3(0.028, 0.06, 0.014), Vector3(0.000, 0.240, 0.215), Color(1.0, 0.80, 0.36), true],
		[HEAD, "box", Vector3(0.018, 0.045, 0.012), Vector3(0.067, 0.222, 0.215), Color(1.0, 0.80, 0.36), true],
		[HEAD, "box", Vector3(0.018, 0.045, 0.012), Vector3(0.117, 0.173, 0.215), Color(1.0, 0.80, 0.36), true],
		[HEAD, "box", Vector3(0.028, 0.06, 0.014), Vector3(0.135, 0.105, 0.215), Color(1.0, 0.80, 0.36), true],
		[HEAD, "box", Vector3(0.018, 0.045, 0.012), Vector3(0.117, 0.038, 0.215), Color(1.0, 0.80, 0.36), true],
		[HEAD, "box", Vector3(0.018, 0.045, 0.012), Vector3(0.068, -0.012, 0.215), Color(1.0, 0.80, 0.36), true],
		[HEAD, "box", Vector3(0.028, 0.06, 0.014), Vector3(0.000, -0.030, 0.215), Color(1.0, 0.80, 0.36), true],
		[HEAD, "box", Vector3(0.018, 0.045, 0.012), Vector3(-0.067, -0.012, 0.215), Color(1.0, 0.80, 0.36), true],
		[HEAD, "box", Vector3(0.018, 0.045, 0.012), Vector3(-0.117, 0.037, 0.215), Color(1.0, 0.80, 0.36), true],
		[HEAD, "box", Vector3(0.028, 0.06, 0.014), Vector3(-0.135, 0.105, 0.215), Color(1.0, 0.80, 0.36), true],
		[HEAD, "box", Vector3(0.018, 0.045, 0.012), Vector3(-0.117, 0.172, 0.215), Color(1.0, 0.80, 0.36), true],
		[HEAD, "box", Vector3(0.018, 0.045, 0.012), Vector3(-0.068, 0.222, 0.215), Color(1.0, 0.80, 0.36), true]],
	# townspeople
	"mara_real": [
		[HEAD, "ball", Vector3(0.30, 0.26, 0.30), Vector3(0, 0.16, -0.03), Color(0.12, 0.10, 0.14), false],
		[HEAD, "box", Vector3(0.28, 0.24, 0.08), Vector3(0, 0.02, -0.13), Color(0.12, 0.10, 0.14), false],
		[CHEST, "tube", Vector3(0.32, 0.10, 0.30), Vector3(0, 0.22, 0.02), Color(0.90, 0.20, 0.55), false],
		[HIPS, "tube", Vector3(0.44, 0.14, 0.36), Vector3(0, 0.04, 0), Color(0.80, 0.55, 0.20), false]],
	"ilse": [
		[HEAD, "tube", Vector3(0.28, 0.10, 0.28), Vector3(0, 0.22, 0), Color(0.92, 0.92, 0.90), false],
		[HEAD, "box", Vector3(0.24, 0.05, 0.05), Vector3(0, 0.10, 0.14), Color(0.8, 0.95, 1.0), true],
		[HIPS, "tube", Vector3(0.56, 0.80, 0.48), Vector3(0, -0.36, 0), Color(0.24, 0.42, 0.32), false],
		[CHEST, "box", Vector3(0.34, 0.46, 0.05), Vector3(0, -0.08, 0.17), Color(0.44, 0.28, 0.16), false]],
	"orin": [
		[HEAD, "ball", Vector3(0.28, 0.24, 0.30), Vector3(0, 0.17, -0.02), Color(0.55, 0.52, 0.50), false],
		[CHEST, "box", Vector3(0.60, 0.18, 0.36), Vector3(0, 0.14, 0), Color(0.48, 0.24, 0.16), false],
		[ARM_L, "tube", Vector3(0.14, 0.26, 0.14), Vector3(0, 0.12, 0), Color(0.55, 0.57, 0.60), false]],
	"oru": [
		[HEAD, "ball", Vector3(0.28, 0.20, 0.28), Vector3(0, 0.18, 0), Color(0.70, 0.70, 0.72), false],
		[CHEST, "box", Vector3(0.56, 0.44, 0.40), Vector3(0, -0.04, 0), Color(0.95, 0.45, 0.12), false],
		[CHEST, "box", Vector3(0.58, 0.05, 0.42), Vector3(0, -0.02, 0), Color(1.0, 0.95, 0.7), true]],
	"marrow": [
		[HEAD, "tube", Vector3(0.10, 0.10, 0.10), Vector3(0.05, 0.10, 0.15), Color(0.3, 0.9, 1.0), true, Vector3(90, 0, 0)],
		[HEAD, "box", Vector3(0.20, 0.12, 0.08), Vector3(0, -0.02, 0.12), Color(0.60, 0.58, 0.55), false],
		[HIPS, "box", Vector3(0.44, 0.66, 0.08), Vector3(0, -0.18, 0.16), Color(0.32, 0.22, 0.15), false]],
	"tansy": [
		[HEAD, "ball", Vector3(0.20, 0.20, 0.20), Vector3(0, 0.28, -0.06), Color(0.60, 0.22, 0.12), false],
		[CHEST, "tube", Vector3(0.34, 0.08, 0.30), Vector3(0, 0.20, 0), Color(1.0, 0.85, 0.3), true],
		[ARM_R, "tube", Vector3(0.15, 0.28, 0.15), Vector3(0, 0.12, 0), Color(0.20, 0.62, 0.66), false],
		[ARM_L, "tube", Vector3(0.15, 0.28, 0.15), Vector3(0, 0.12, 0), Color(0.85, 0.32, 0.45), false],
		[HIPS, "tube", Vector3(0.50, 0.50, 0.42), Vector3(0, -0.22, 0), Color(0.45, 0.20, 0.42), false]],
	"clerk": [
		[HEAD, "box", Vector3(0.24, 0.06, 0.26), Vector3(0, 0.22, 0), Color(0.05, 0.05, 0.07), false],
		[HEAD, "tube", Vector3(0.09, 0.03, 0.09), Vector3(0.05, 0.10, 0.15), Color(1.0, 0.8, 0.3), true, Vector3(90, 0, 0)],
		[CHEST, "box", Vector3(0.40, 0.42, 0.28), Vector3(0, -0.06, 0.01), Color(0.35, 0.08, 0.12), false]],
	"wife": [
		[HEAD, "ball", Vector3(0.16, 0.16, 0.16), Vector3(0, 0.28, -0.08), Color(0.25, 0.24, 0.26), false],
		[HIPS, "tube", Vector3(0.52, 0.80, 0.44), Vector3(0, -0.36, 0), Color(0.58, 0.14, 0.16), false]],
	"child": [
		[CHEST, "tube", Vector3(0.54, 0.80, 0.50), Vector3(0, -0.24, 0), Color(0.92, 0.80, 0.32), false],
		[CHEST, "box", Vector3(0.28, 0.30, 0.16), Vector3(0, 0.0, -0.28), Color(1.0, 0.65, 0.2), true]],
	"old_man": [
		[HEAD, "ball", Vector3(0.30, 0.22, 0.30), Vector3(0, 0.17, -0.02), Color(0.92, 0.92, 0.92), false],
		[CHEST, "box", Vector3(0.44, 0.40, 0.30), Vector3(0, -0.04, 0), Color(0.36, 0.10, 0.14), false]],
	"hood": [
		[HEAD, "ball", Vector3(0.36, 0.38, 0.38), Vector3(0, 0.12, -0.03), Color(0.22, 0.38, 0.30), false],
		[HIPS, "tube", Vector3(0.50, 0.66, 0.42), Vector3(0, -0.30, 0), Color(0.22, 0.38, 0.30), false]],
	"shawl": [
		[HEAD, "ball", Vector3(0.32, 0.30, 0.34), Vector3(0, 0.14, -0.02), Color(0.62, 0.42, 0.50), false],
		[CHEST, "ball", Vector3(0.66, 0.40, 0.44), Vector3(0, 0.02, 0), Color(0.62, 0.42, 0.50), false]],
	"cap": [
		[HEAD, "tube", Vector3(0.29, 0.10, 0.29), Vector3(0, 0.21, 0), Color(0.85, 0.52, 0.16), false],
		[HEAD, "box", Vector3(0.20, 0.03, 0.14), Vector3(0, 0.18, 0.18), Color(0.85, 0.52, 0.16), false]],
}

static func has(id: String) -> bool:
	return SETS.has(id)

static var _mesh_cache: Dictionary = {}
static var _paint: StandardMaterial3D

static func _shape(kind: String, size: Vector3) -> PrimitiveMesh:
	match kind:
		"ball":
			var s := SphereMesh.new()
			s.radius = 0.5
			s.height = 1.0
			s.radial_segments = 14
			s.rings = 7
			return s
		"tube":
			var c := CylinderMesh.new()
			c.top_radius = 0.42
			c.bottom_radius = 0.5
			c.height = 1.0
			c.radial_segments = 14
			c.rings = 1
			return c
	var b := BoxMesh.new()
	b.size = Vector3.ONE
	return b

## bone -> ArrayMesh (surface 0 paint, surface 1 glow), shared by every copy of this outfit.
static func _meshes(id: String) -> Dictionary:
	if _mesh_cache.has(id):
		return _mesh_cache[id]
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.resource_name = "gear_paint"
		_paint.vertex_color_use_as_albedo = true
		_paint.roughness = 0.6
		_paint.rim_enabled = true
		_paint.rim = 0.3
	var by_bone: Dictionary = {}
	for part in SETS[id]:
		if not by_bone.has(part[0]):
			by_bone[part[0]] = [null, null, Color.WHITE]
		var k := 1 if part[5] else 0
		if by_bone[part[0]][k] == null:
			by_bone[part[0]][k] = SurfaceTool.new()
			(by_bone[part[0]][k] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
		if part[5]:
			by_bone[part[0]][2] = part[4]
		var rot: Vector3 = part[6] if part.size() > 6 else Vector3.ZERO
		var b := Basis.from_euler(rot * PI / 180.0) * Basis.from_scale(part[2])
		var arr := _shape(part[1], part[2]).get_mesh_arrays()
		var nb := b.inverse().transposed()
		var st: SurfaceTool = by_bone[part[0]][k]
		for i in arr[Mesh.ARRAY_INDEX]:
			st.set_color(part[4])
			st.set_normal((nb * (arr[Mesh.ARRAY_NORMAL][i] as Vector3)).normalized())
			st.add_vertex(b * (arr[Mesh.ARRAY_VERTEX][i] as Vector3) + part[3])
	var out: Dictionary = {}
	for bone in by_bone:
		var am := ArrayMesh.new()
		for k in 2:
			if by_bone[bone][k] == null:
				continue
			(by_bone[bone][k] as SurfaceTool).commit(am)
			var m: StandardMaterial3D = _paint
			if k == 1:
				m = StandardMaterial3D.new()
				m.resource_name = "telegraph_glow"
				m.albedo_color = (by_bone[bone][2] as Color) * 0.5
				m.emission_enabled = true
				m.emission = by_bone[bone][2]
				m.emission_energy_multiplier = 1.6
			am.surface_set_material(am.get_surface_count() - 1, m)
		out[bone] = am
	_mesh_cache[id] = out
	return out

## Hang the outfit on `skel`. Returns the new meshes (their glow surface is a normal `telegraph_glow`).
static func dress(skel: Skeleton3D, id: String) -> Array[MeshInstance3D]:
	var made: Array[MeshInstance3D] = []
	if skel == null or not SETS.has(id):
		return made
	var ms := _meshes(id)
	for bone in ms:
		if skel.find_bone(bone) < 0:
			push_warning("GearKit: no bone " + bone)
			continue
		var ba := BoneAttachment3D.new()
		ba.name = "Gear_" + String(bone).validate_node_name()
		skel.add_child(ba)
		ba.bone_name = bone
		var mi := MeshInstance3D.new()
		mi.mesh = ms[bone]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ba.add_child(mi)
		made.append(mi)
	return made
