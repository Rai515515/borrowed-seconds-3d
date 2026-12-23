class_name BlobShadow
extends MeshInstance3D
## Cheap fake shadow (no real-time shadows on mobile): a dark soft disc on the ground under its parent.
@export var radius: float = 0.55
@export var max_height: float = 6.0
static var _tex: GradientTexture2D
static var _ring: GradientTexture2D
var crowd_ring: bool = false     # the hero: the shadow becomes a bright ring while he is surrounded
var _ring_on: bool = false
var _look_t: float = 0.0

func _ready() -> void:
	top_level = true
	if _tex == null:
		_tex = GradientTexture2D.new()
		_tex.fill = GradientTexture2D.FILL_RADIAL
		_tex.fill_from = Vector2(0.5, 0.5)
		_tex.fill_to = Vector2(1.0, 0.5)
		_tex.width = 64
		_tex.height = 64
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.0)])
		g.offsets = PackedFloat32Array([0.15, 1.0])
		_tex.gradient = g
	var q := QuadMesh.new()
	q.size = Vector2(radius * 2.0, radius * 2.0)
	q.orientation = PlaneMesh.FACE_Y
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _tex
	m.no_depth_test = false
	m.render_priority = -1
	q.material = m
	mesh = q
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _process(_d: float) -> void:
	var p := get_parent() as Node3D
	if p == null:
		return
	if crowd_ring:
		_look_t -= _d
		if _look_t <= 0.0:
			_look_t = 0.25
			_set_ring(_crowd(p) >= 3)
	var from := p.global_position + Vector3(0, 0.3, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -max_height, 0), CombatConsts.L_WORLD)
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		visible = false
		return
	visible = true
	var y: float = hit["position"].y + 0.02
	var at: Vector3 = p.smooth_position() if p.has_method("smooth_position") else p.global_position
	global_position = Vector3(at.x, y + (0.02 if _ring_on else 0.0), at.z)
	var h := clampf((p.global_position.y - y) / max_height, 0.0, 1.0)
	scale = Vector3.ONE * lerpf(1.0, 0.5, h)

func _crowd(p: Node3D) -> int:
	var n := 0
	for t in get_tree().get_nodes_in_group("clockers"):
		if (t as Node3D).global_position.distance_squared_to(p.global_position) < 49.0:
			n += 1
	return n

func _set_ring(on: bool) -> void:
	if on == _ring_on:
		return
	_ring_on = on
	if _ring == null:
		_ring = _tex.duplicate()
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.55, 0.72, 0.8, 0.88, 1.0])
		g.colors = PackedColorArray([Color(0, 0, 0, 0.5), Color(0, 0.05, 0.1, 0.35), Color(0.2, 0.95, 1.0, 0.25), Color(0.5, 1.0, 1.0, 0.95), Color(0.2, 0.95, 1.0, 0.25), Color(0.2, 0.95, 1.0, 0.0)])
		_ring.gradient = g
	((mesh as QuadMesh).material as StandardMaterial3D).albedo_texture = _ring if on else _tex
	(mesh as QuadMesh).size = Vector2.ONE * radius * (3.4 if on else 2.0)
