class_name PlayerState
extends Node
## Base for the player's node-based states. `player` is set by Player.
var player: Player

func enter(_args: Dictionary = {}) -> void:
	pass

func exit() -> void:
	pass

func physics_update(_delta: float) -> void:
	pass
