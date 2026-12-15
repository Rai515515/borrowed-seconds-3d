class_name BlobShadow
extends MeshInstance3D
## Cheap fake shadow (no real-time shadows on mobile): a dark soft disc on the ground under its parent.
@export var radius: float = 0.55
@export var max_height: float = 6.0
static var _tex: GradientTexture2D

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
	var from := p.global_position + Vector3(0, 0.3, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -max_height, 0), CombatConsts.L_WORLD)
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		visible = false
		return
	visible = true
	var y: float = hit["position"].y + 0.02
	global_position = Vector3(p.global_position.x, y, p.global_position.z)
	var h := clampf((p.global_position.y - y) / max_height, 0.0, 1.0)
	scale = Vector3.ONE * lerpf(1.0, 0.5, h)
