extends SceneTree
var fails := 0
func check(ok: bool, msg: String) -> void:
	if not ok:
		fails += 1
		print("FAIL ", msg)

func _init() -> void:
	var b := InputBuffer.new()
	check(is_equal_approx(b.window, 0.15), "window is 0.15 s")
	b.push(&"attack", 1.0)
	check(b.has(&"attack", 1.10), "still buffered at +0.10")
	check(b.has(&"attack", 1.15), "still buffered at +0.15")
	check(not b.has(&"attack", 1.16), "expired at +0.16")
	check(not b.consume(&"attack", 1.20), "cannot consume an expired press")
	b.push(&"dodge", 2.0)
	check(b.consume(&"dodge", 2.05), "consume inside window")
	check(not b.has(&"dodge", 2.06), "consumed press is gone")
	b.push(&"jump", 3.0)
	b.push(&"jump", 3.2)
	check(b.has(&"jump", 3.3), "a newer press refreshes the buffer")
	b.clear()
	check(not b.has(&"jump", 3.3), "clear empties it")
	print("unit input_buffer: ", "ok" if fails == 0 else "%d failed" % fails)
	quit(1 if fails > 0 else 0)
