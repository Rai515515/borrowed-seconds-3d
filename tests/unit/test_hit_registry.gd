extends SceneTree
var fails := 0
func check(ok: bool, msg: String) -> void:
	if not ok:
		fails += 1
		print("FAIL ", msg)

func _init() -> void:
	var r := HitRegistry.new()
	var a := Node.new()
	var b := Node.new()
	check(r.try_register(a), "first hit on A registers")
	check(not r.try_register(a), "second hit on A in the same swing is refused")
	check(r.try_register(b), "B is a different target")
	check(r.count() == 2, "two targets counted")
	r.clear()
	check(r.try_register(a), "after clear (new swing) A can be hit again")
	a.free()
	b.free()
	print("unit hit_registry: ", "ok" if fails == 0 else "%d failed" % fails)
	quit(1 if fails > 0 else 0)
