class_name ObjectiveMarker
extends Control
## Where to go next: a chevron over the goal, or an arrow on the screen edge when it is out of view,
## plus a light column standing on the spot. MissionController calls point_at() / clear().
const EDGE := Vector2(96, 84)        # keeps the arrow clear of the HUD corners and thumbs
const COL := Color(1.0, 0.82, 0.25)

var target: Vector3 = Vector3.INF
var _beacon: MeshInstance3D
var _sign: Label3D
var _t: float = 0.0

func _init() -> void:
	set_meta("hud_underlay", true)     # a screen-wide drawing layer, not a panel that covers buttons
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func point_at(at: Vector3, world: Node3D, caption: String = "") -> void:
	target = at
	if _beacon == null or not is_instance_valid(_beacon):
		_make_beacon(world)
	_beacon.global_position = at + Vector3(0, 3.0, 0)
	_beacon.visible = true
	_sign.global_position = at + Vector3(0, 2.7, 0)
	_sign.text = caption
	_sign.visible = caption != ""

func clear() -> void:
	target = Vector3.INF
	if _beacon != null and is_instance_valid(_beacon):
		_beacon.visible = false
		_sign.visible = false
	queue_redraw()

func _make_beacon(world: Node3D) -> void:
	_beacon = MeshInstance3D.new()
	_beacon.name = "ObjectiveBeacon"
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.22
	mesh.bottom_radius = 0.55
	mesh.height = 6.0
	mesh.radial_segments = 12
	mesh.cap_top = false
	mesh.cap_bottom = false
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(COL, 0.20)
	mesh.material = mat
	_beacon.mesh = mesh
	_beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(_beacon)
	_sign = Label3D.new()
	_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sign.font = Ui.TITLE
	_sign.font_size = 72
	_sign.pixel_size = 0.006
	_sign.modulate = COL
	_sign.outline_size = 14
	world.add_child(_sign)

func _process(delta: float) -> void:
	_t += delta
	if target != Vector3.INF:
		queue_redraw()

func _draw() -> void:
	if target == Vector3.INF:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var view := get_viewport_rect().size
	var head := target + Vector3(0, 2.0, 0)
	var behind := cam.is_position_behind(head)
	var p := cam.unproject_position(head)
	var box := Rect2(EDGE, view - EDGE * 2.0)
	var metres := int(round(Vector2(cam.global_position.x - target.x, cam.global_position.z - target.z).length()))
	var dir := Vector2.DOWN
	if behind or not box.has_point(p):
		var centre := view * 0.5
		var local := cam.global_transform.affine_inverse() * head
		dir = Vector2(local.x, -local.y)
		if behind and absf(dir.x) < 0.5:
			dir = Vector2(0.0, 1.0)          # straight behind: point down, turn round
		dir = dir.normalized()
		var reach := box.size * 0.5
		var k := minf(reach.x / maxf(absf(dir.x), 0.001), reach.y / maxf(absf(dir.y), 0.001))
		p = centre + dir * k
	else:
		p.y -= 6.0 * absf(sin(_t * 3.0))
	var side := dir.orthogonal()
	var tri := PackedVector2Array([p + dir * 18.0, p - dir * 10.0 + side * 16.0, p - dir * 4.0, p - dir * 10.0 - side * 16.0])
	draw_colored_polygon(tri, COL)
	tri.append(tri[0])
	draw_polyline(tri, Color(0, 0, 0, 0.85), 2.5, true)
	var label := "%d m" % metres
	var at := p - dir * 34.0 + Vector2(-20, 6)
	draw_string_outline(Ui.TITLE, at, label, HORIZONTAL_ALIGNMENT_CENTER, 40, 16, 6, Color(0, 0, 0, 0.85))
	draw_string(Ui.TITLE, at, label, HORIZONTAL_ALIGNMENT_CENTER, 40, 16, COL)
