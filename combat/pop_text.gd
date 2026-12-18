class_name PopText
extends RefCounted
## Short floating word over a spot ("BLOCK", "RETURNED", "-1s"). Pooled per parent (up to POOL_MAX labels).
const POOL_MAX := 8
const LIFE := 0.7

static func spawn(parent: Node, pos: Vector3, text: String, color: Color) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var pool: Array = parent.get_meta("pop_pool", [])
	if pool.is_empty():
		parent.set_meta("pop_pool", pool)
	var l: Label3D = null
	for p in pool:
		if not p.visible:
			l = p
			break
	if l == null and pool.size() < POOL_MAX:
		l = Label3D.new()
		l.font_size = 64
		l.outline_size = 16
		l.pixel_size = 0.006
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		parent.add_child(l)
		pool.append(l)
	if l == null:
		l = pool[0] as Label3D
		var old = l.get_meta("tween")
		if old is Tween and old.is_valid():
			old.kill()
	l.text = text
	l.modulate = color
	l.position = Vector3.ZERO
	l.visible = true
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y + 0.9, LIFE)
	tw.parallel().tween_property(l, "modulate:a", 0.0, LIFE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if is_instance_valid(l):
			l.visible = false
			l.set_meta("tween", null))
	l.set_meta("tween", tw)
