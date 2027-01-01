class_name ThreatMarks
extends Node2D
## A Node2D on purpose: it is an overlay, not a HUD box, so layout checks must not treat it as one.
## S10: an arrow on the screen edge for a melee wind-up the camera cannot see, and a red one toward whoever just hit him.
## Reads state only; changes no timing or damage.
const HURT_S := 0.9
const EDGE := 0.06
var player: Player
var size: Vector2            # the screen, refreshed every frame
var marks: Array = []          # [screen position, outward direction, colour] of this frame (tests read it)
var _from := Vector3.ZERO
var _hurt := 0.0
var _paint: Node2D           # above the touch buttons (layer 11), or an arrow could hide under a thumb button

func _ready() -> void:
	size = get_viewport_rect().size
	var top := CanvasLayer.new()
	top.layer = 12
	add_child(top)
	_paint = Node2D.new()
	_paint.draw.connect(_draw_marks)
	top.add_child(_paint)
	Events.hit_landed.connect(func(source: Node, target: Node, _amount: float) -> void:
		if target == player and is_instance_valid(source) and source is Node3D:
			_from = (source as Node3D).global_position
			_hurt = HURT_S)

## Screen-edge point and direction toward a world position. `cam` space works for points behind the lens too.
func _edge(cam: Camera3D, at: Vector3) -> Array:
	var local := cam.global_transform.affine_inverse() * at
	var dir := Vector2(local.x, -local.y)
	if local.z > 0.0:          # behind the camera: show it low, on its side
		dir.y = maxf(dir.y, 0.35 * absf(dir.x) + 0.01)
	dir = dir.normalized() if dir.length() > 0.001 else Vector2.DOWN
	var half := size * (0.5 - EDGE)
	var k := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
	return [size * 0.5 + dir * k, dir]

func _in_view(cam: Camera3D, at: Vector3) -> bool:
	return not cam.is_position_behind(at) and Rect2(Vector2.ZERO, size).grow(-8.0).has_point(cam.unproject_position(at))

func _process(delta: float) -> void:
	size = get_viewport_rect().size
	_hurt = maxf(_hurt - delta, 0.0)
	var had := not marks.is_empty()
	marks.clear()
	var cam := get_viewport().get_camera_3d()
	if cam != null and player != null and is_instance_valid(player):
		for n in get_tree().get_nodes_in_group("clockers"):
			var e := n as Clocker
			if e != null and e.state_name == &"windup" and not _in_view(cam, e.global_position + Vector3(0, 1.1, 0)):
				marks.append(_edge(cam, e.global_position + Vector3(0, 1.1, 0)) + [e.data.telegraph_color])
		if _hurt > 0.0:
			marks.append(_edge(cam, _from + Vector3(0, 1.1, 0)) + [Color(1.0, 0.25, 0.2, minf(_hurt / 0.4, 1.0))])
	var hud := get_parent() as CanvasLayer
	_paint.visible = (hud == null or hud.visible) and not get_tree().paused
	if had or not marks.is_empty():
		_paint.queue_redraw()

func _draw_marks() -> void:
	var k := maxf(size.y * 0.035, 10.0)
	for m in marks:
		var p: Vector2 = m[0]
		var d: Vector2 = m[1]
		var s := d.orthogonal()
		var pts := PackedVector2Array([p + d * k, p - d * k * 0.35 + s * k, p - d * k * 0.35 - s * k])
		_paint.draw_colored_polygon(pts, m[2])
		_paint.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color(0.05, 0.05, 0.07, (m[2] as Color).a), 2.0)
