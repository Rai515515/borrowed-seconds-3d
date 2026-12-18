class_name SlashTrail
extends MeshInstance3D
## Additive cyan ribbon behind the blade: keeps the last 0.12 s of blade positions while a swing is live.
const LIFE := 0.09
## blade ends in the weapon's local space
const BASE := Vector3(0, 0.7, 0)
const TIP := Vector3(0, 1.1, 0)
var anchor: Node3D
var _on: bool = false
var _pts: Array = []   # [age, base, tip]
var _im := ImmediateMesh.new()
static var _mat: StandardMaterial3D

static func _trail_mat() -> StandardMaterial3D:
	if _mat == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true
		_mat = m
	return _mat

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material_override = _trail_mat()

func emit_now(on: bool) -> void:
	_on = on

func _process(delta: float) -> void:
	for p in _pts:
		p[0] += delta
	while not _pts.is_empty() and _pts[0][0] > LIFE:
		_pts.pop_front()
	if _on and anchor != null and anchor.is_inside_tree():
		var x := anchor.global_transform
		_pts.append([0.0, x * BASE, x * TIP])
	_im.clear_surfaces()
	if _pts.size() < 2:
		return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for p in _pts:
		var a := 1.0 - float(p[0]) / LIFE
		_im.surface_set_color(Color(0.1, 0.8, 1.0, 0.05 * a))
		_im.surface_add_vertex(p[1])
		_im.surface_set_color(Color(0.45, 0.95, 1.0, 0.45 * a))
		_im.surface_add_vertex(p[2])
	_im.surface_end()
