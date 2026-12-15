class_name EnemyState
extends Node
## Base for the Clocker's node-based states. `enemy` is set by the Clocker. physics_update gets the SCALED delta.
var enemy: Clocker
var t: float = 0.0

func enter(_args: Dictionary = {}) -> void:
	t = 0.0

func exit() -> void:
	pass

func physics_update(_dt: float) -> void:
	t += _dt
