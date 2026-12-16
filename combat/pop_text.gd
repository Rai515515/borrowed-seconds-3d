class_name PopText
extends RefCounted
## Short floating word over a spot ("BLOCK", "RETURNED", "-1s").
static func spawn(parent: Node, pos: Vector3, text: String, color: Color) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var l := Label3D.new()
	l.text = text
	l.modulate = color
	l.font_size = 64
	l.outline_size = 16
	l.pixel_size = 0.006
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	parent.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y + 0.9, 0.7)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN)
	tw.tween_callback(l.queue_free)
