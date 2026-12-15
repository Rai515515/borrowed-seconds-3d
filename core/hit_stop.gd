extends Node
## Per-entity freeze helper. TODO: M1. Never use Engine.time_scale.
signal hitstop_started(target: Node, duration: float)
func request(target: Node, duration: float) -> void:
	hitstop_started.emit(target, duration)
