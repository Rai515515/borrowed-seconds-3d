class_name DialBatch
extends RefCounted
## Collects a dial's lines, arcs and discs and paints them as ONE triangle list (one draw call instead of one each).
## Soft edges are kept: each stroke fades out over FEATHER on both sides, like draw_line(..., antialiased = true).
const FEATHER := 0.9
var pts := PackedVector2Array()
var cols := PackedColorArray()
var idx := PackedInt32Array()

func line(a: Vector2, b: Vector2, col: Color, width: float) -> void:
	stroke(PackedVector2Array([a, b]), col, width)

func arc(c: Vector2, radius: float, from: float, to: float, count: int, col: Color, width: float) -> void:
	var p := PackedVector2Array()
	p.resize(count)
	for i in count:
		p[i] = c + Vector2.from_angle(lerpf(from, to, i / float(count - 1))) * radius
	stroke(p, col, width)

func circle(c: Vector2, radius: float, col: Color) -> void:
	var n := clampi(int(radius * 2.0), 16, 64)
	var mid := pts.size()
	pts.append(c)
	cols.append(col)
	var clear := Color(col, 0.0)
	for i in n:
		var d := Vector2.from_angle(TAU * i / n)
		pts.append(c + d * (radius - FEATHER * 0.5))
		cols.append(col)
		pts.append(c + d * (radius + FEATHER * 0.5))
		cols.append(clear)
	for i in n:
		var u := mid + 1 + i * 2
		var v := mid + 1 + ((i + 1) % n) * 2
		idx.append_array(PackedInt32Array([mid, u, v, u, u + 1, v + 1, u, v + 1, v]))

func stroke(path: PackedVector2Array, col: Color, width: float) -> void:
	var n := path.size()
	if n < 2 or col.a <= 0.0:
		return
	var closed := path[0].distance_squared_to(path[n - 1]) < 0.01
	var core := maxf(width * 0.5 - 0.2, 0.0)
	var edge := core + FEATHER
	var clear := Color(col, 0.0)
	var base := pts.size()
	for i in n:
		var prev := path[i - 1] if i > 0 else (path[n - 2] if closed else path[0])
		var next := path[i + 1] if i < n - 1 else (path[1] if closed else path[n - 1])
		var normal := (next - prev).normalized().orthogonal()
		for off in [-edge, -core, core, edge]:
			pts.append(path[i] + normal * off)
		cols.append(clear)
		cols.append(col)
		cols.append(col)
		cols.append(clear)
	for i in n - 1:
		var a := base + i * 4
		for s in 3:
			idx.append_array(PackedInt32Array([a + s, a + s + 1, a + s + 5, a + s, a + s + 5, a + s + 4]))

func polygon(p: PackedVector2Array, col: Color) -> void:
	var base := pts.size()
	for t in Geometry2D.triangulate_polygon(p):
		idx.append(base + t)
	for v in p:
		pts.append(v)
		cols.append(col)

func rect(r: Rect2, col: Color) -> void:
	polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), col)

## Paint what has been collected, then start again (so text can sit between two batches).
func flush(on: CanvasItem) -> void:
	if idx.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), idx, pts, cols)
	pts = PackedVector2Array()
	cols = PackedColorArray()
	idx = PackedInt32Array()
