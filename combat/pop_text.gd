class_name PopText
extends RefCounted
## Short floating word over a spot ("BLOCK", "RETURNED", "-1s"). Pooled per parent; max 3 alive, at most 40 px tall on screen.
## A new word that would cover a live one starts just above it; all words rise at the same speed, so they stay apart.
const POOL_MAX := 8
const MAX_ALIVE := 3
const MAX_PX := 40.0
const FONT_SIZE := 64
const BASE_PIXEL_SIZE := 0.006
const RISE := 0.9
const LIFE := 0.7

static func spawn(parent: Node, pos: Vector3, text: String, color: Color) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var pool: Array = parent.get_meta("pop_pool", [])
	if pool.is_empty():
		parent.set_meta("pop_pool", pool)
	var live: Array = parent.get_meta("pop_live", [])
	if not parent.has_meta("pop_live"):
		parent.set_meta("pop_live", live)
	for i in range(live.size() - 1, -1, -1):
		if not is_instance_valid(live[i]) or not (live[i] as Label3D).visible:
			live.remove_at(i)
	var l: Label3D = null
	if live.size() >= MAX_ALIVE:
		l = live.pop_front() as Label3D   # recycle the oldest word, so never more than 3 show
		var old = l.get_meta("tween")
		if old is Tween and old.is_valid():
			old.kill()
	if l == null:
		for p in pool:
			if is_instance_valid(p) and not p.visible:
				l = p
				break
	if l == null and pool.size() < POOL_MAX:
		l = Label3D.new()
		l.font_size = FONT_SIZE
		l.font = Ui.TITLE
		l.outline_size = 16
		l.pixel_size = BASE_PIXEL_SIZE
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		parent.add_child(l)
		pool.append(l)
	if l == null:
		l = pool[0] as Label3D
		var old2 = l.get_meta("tween")
		if old2 is Tween and old2.is_valid():
			old2.kill()
	live.append(l)
	l.text = text
	l.modulate = color
	l.outline_modulate = Color(Ui.INK, 1.0)
	l.position = Vector3.ZERO
	l.visible = true
	l.global_position = pos
	l.pixel_size = _fit_pixel_size(parent, pos)
	_step_clear(l, live)
	l.pixel_size = _fit_pixel_size(parent, l.global_position)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y + RISE, LIFE)
	tw.parallel().tween_property(l, "modulate:a", 0.0, LIFE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, LIFE).set_ease(Tween.EASE_IN)   # or a black ghost of the word stays
	tw.tween_callback(func() -> void:
		if is_instance_valid(l):
			l.visible = false
			l.set_meta("tween", null))
	l.set_meta("tween", tw)

## Godot 4.7.2 cannot unproject points at zero camera-space depth.
## Skip labels on/behind the near plane, including the second sample used for pixel size.
static func can_project(cam: Camera3D, pos: Vector3) -> bool:
	return cam != null and (cam.get_camera_transform().affine_inverse() * pos).z < -maxf(cam.near, 0.001)

## Move `l` up until it covers no other live word (screen space).
static func _step_clear(l: Label3D, live: Array) -> void:
	var cam := l.get_viewport().get_camera_3d()
	if not can_project(cam, l.global_position):
		return
	for _i in MAX_ALIVE:
		var hit := false
		for o in live:
			if o == l or not is_instance_valid(o) or not o.visible or not can_project(cam, o.global_position):
				continue
			var mine := screen_rect(l, cam)
			var other := screen_rect(o, cam)
			if not mine.intersects(other):
				continue
			if not can_project(cam, l.global_position) or not can_project(cam, l.global_position + Vector3.UP):
				return
			var up_px := cam.unproject_position(l.global_position).y - cam.unproject_position(l.global_position + Vector3.UP).y
			if up_px < 1.0:
				return   # looking straight up or down: height does not separate words
			l.global_position.y += (mine.end.y - other.position.y + 2.0) / up_px
			hit = true
		if not hit:
			return

## The word's box on screen.
static func screen_rect(l: Label3D, cam: Camera3D) -> Rect2:
	if not can_project(cam, l.global_position) or not can_project(cam, l.global_position + cam.global_basis.y):
		return Rect2()
	var at := cam.unproject_position(l.global_position)
	var px := cam.unproject_position(l.global_position + cam.global_basis.y).distance_to(at) * l.pixel_size
	var size := Ui.TITLE.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE) * px
	return Rect2(at - size * 0.5, size)

## Pixel size so the word is never taller than MAX_PX on screen, at the start and at the top of its rise.
static func _fit_pixel_size(parent: Node, pos: Vector3) -> float:
	var vp := parent.get_viewport()
	if vp == null:
		return BASE_PIXEL_SIZE
	var cam := vp.get_camera_3d()
	if cam == null:
		return BASE_PIXEL_SIZE
	var best := BASE_PIXEL_SIZE
	for p in [pos, pos + Vector3(0, RISE, 0)]:
		if not can_project(cam, p) or not can_project(cam, p + Vector3.UP):
			continue
		var px_per_unit := cam.unproject_position(p).distance_to(cam.unproject_position(p + Vector3(0, 1.0, 0)))
		if px_per_unit < 0.001:
			continue
		best = minf(best, MAX_PX / (FONT_SIZE * px_per_unit))
	return best
