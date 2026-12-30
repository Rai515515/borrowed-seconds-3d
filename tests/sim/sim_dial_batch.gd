extends Node
## HUD batching: every shape must land in one valid triangle list (bad indices would draw nothing on screen).
func _ready() -> void:
	var g := DialBatch.new()
	g.circle(Vector2(50, 50), 30.0, Color.BLACK)
	g.arc(Vector2(50, 50), 32.0, 0.0, TAU, 48, Color.WHITE, 1.5)
	g.line(Vector2.ZERO, Vector2(10, 10), Color.RED, 4.0)
	g.rect(Rect2(0, 0, 8, 4), Color.BLUE)
	var before := g.idx.size()
	g.line(Vector2.ZERO, Vector2(10, 0), Color(1, 1, 1, 0.0), 2.0)   # fully see-through: skipped
	var ok := g.idx.size() == before and g.idx.size() % 3 == 0 and g.pts.size() == g.cols.size()
	for i in g.idx:
		ok = ok and i >= 0 and i < g.pts.size()
	var c := Control.new()
	add_child(c)
	g.flush(c)
	ok = ok and g.idx.is_empty() and g.pts.is_empty()
	print("SIM PASS" if ok else "SIM FAIL dial batch")
	get_tree().quit(0 if ok else 1)
