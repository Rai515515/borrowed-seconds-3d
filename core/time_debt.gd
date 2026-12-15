extends Node
## Seconds / Overclock / Debt. world_scale is read by enemies+projectiles (never Engine.time_scale).
## TODO: M2 economy.
signal world_scale_changed(scale: float)
var world_scale: float = 1.0:
	set(v):
		world_scale = v
		world_scale_changed.emit(v)
var seconds: float = 10.0
var debt: float = 0.0
