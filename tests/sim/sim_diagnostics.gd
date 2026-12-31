extends Node
## Diagnostics: percentiles, the error count (warnings left out), and the BS3D_PERF window running in a real tree.
## Run: godot --headless --fixed-fps 60 res://tests/sim/sim_diagnostics.tscn
const Counter := preload("res://ui/fps_counter.gd")
var fails := 0

func check(ok: bool, msg: String) -> void:
	print("  ok   " if ok else "  FAIL ", msg)
	if not ok:
		fails += 1

func _ready() -> void:
	var a := PackedFloat32Array()
	for i in range(1, 101):
		a.append(i)
	check(Counter.percentile(a, 50) == 50.0 and Counter.percentile(a, 99) == 99.0, "percentiles of 1..100: p50 50, p99 99")
	check(Counter.percentile(PackedFloat32Array(), 95) == 0.0, "no frames: 0, no error")
	var e := Counter.ErrorCount.new()
	e._log_error("f", "x.gd", 1, "c", "", false, Logger.ERROR_TYPE_WARNING, [])
	e._log_error("f", "x.gd", 1, "c", "", false, Logger.ERROR_TYPE_SCRIPT, [])
	check(e.count == 1, "errors counted, warnings not (%d)" % e.count)
	var c := Counter.new() as Label
	add_child(c)
	for i in 400:   # past one 5 s window
		await get_tree().process_frame
	check(is_instance_valid(c) and c.text.contains("FPS"), "counter runs through a logging window")
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
