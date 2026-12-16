extends Node
## Seconds / Overclock / Debt. world_scale is read by enemies+projectiles (never Engine.time_scale).
## M1a: only the perfect-dodge slow-mo. TODO(M2): the economy.
signal world_scale_changed(scale: float)
var world_scale: float = 1.0:
	set(v):
		world_scale = v
		world_scale_changed.emit(v)
var seconds: float = 10.0
var debt: float = 0.0
var _slow_left: float = 0.0

## The Collector's hits: take Seconds; with none left it becomes Debt.
func steal(amount: float) -> void:
	var from_bar := minf(seconds, amount)
	seconds -= from_bar
	debt += amount - from_bar
	_changed()

func _changed() -> void:
	var ev := get_node_or_null("/root/Events") if is_inside_tree() else null
	if ev != null:
		ev.seconds_changed.emit(seconds, debt)

func slow_mo(scale: float, duration: float) -> void:
	world_scale = scale
	_slow_left = duration

func refund_debt(_seconds: float) -> void:
	pass # TODO(M2): perfect dodge refunds debt

func _process(delta: float) -> void:
	if _slow_left > 0.0:
		_slow_left -= delta
		if _slow_left <= 0.0:
			world_scale = 1.0
