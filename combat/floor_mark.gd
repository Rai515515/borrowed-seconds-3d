class_name FloorMark
extends MeshInstance3D
## Flat warning shape on the floor. Brightens over `life` seconds (game time), then removes itself.
var life: float = 1.0
var t: float = 0.0
var mat: StandardMaterial3D
var peak: float = 0.45

## Ring sector between r0..r1. angle 0 = -Z, spans [from, from + span].
static func sector(parent: Node, pos: Vector3, r0: float, r1: float, from: float, span: float, color: Color, seconds: float) -> FloorMark:
	var f := FloorMark.new()
	f.life = seconds
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := maxi(int(span / 0.2), 2)
	for i in steps:
		var a := from + span * i / steps
		var b := from + span * (i + 1) / steps
		var da := Vector3(-sin(a), 0, -cos(a))
		var db := Vector3(-sin(b), 0, -cos(b))
		for v in [da * r0, da * r1, db * r1, da * r0, db * r1, db * r0]:
			im.surface_add_vertex(v)
	im.surface_end()
	f.mesh = im
	f._setup(parent, pos, color)
	return f

static func circle(parent: Node, pos: Vector3, radius: float, color: Color, seconds: float) -> FloorMark:
	sector(parent, pos, radius - 0.12, radius, 0.0, TAU, color, seconds)
	var f := sector(parent, pos, 0.0, radius - 0.12, 0.0, TAU, color, seconds)
	f.peak = 0.12
	return f

## Strip from `from` along `dir`.
static func line(parent: Node, from: Vector3, dir: Vector3, length: float, width: float, color: Color, seconds: float) -> FloorMark:
	var f := FloorMark.new()
	f.life = seconds
	var d := Vector3(dir.x, 0, dir.z).normalized()
	var s := d.cross(Vector3.UP) * width * 0.5
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [-s, s, d * length + s, -s, d * length + s, d * length - s]:
		im.surface_add_vertex(v)
	im.surface_end()
	f.mesh = im
	f._setup(parent, from, color)
	return f

func _setup(parent: Node, pos: Vector3, color: Color) -> void:
	mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(color.r, color.g, color.b, 0.1)
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_to_group("floor_marks")
	parent.add_child(self)
	global_position = Vector3(pos.x, pos.y + 0.06, pos.z)

func _physics_process(delta: float) -> void:
	t += delta * TimeDebt.world_scale
	mat.albedo_color.a = lerpf(minf(0.1, peak), peak, clampf(t / maxf(life, 0.01), 0.0, 1.0))
	if t >= life:
		queue_free()
