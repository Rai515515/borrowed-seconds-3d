class_name PlayerInput
extends Node
## Reads keyboard/gamepad. `simulated = true` lets tests drive it (tests/sim).
var simulated: bool = false
var sim_move: Vector2 = Vector2.ZERO
var _held: Dictionary = {}
var _queue: Dictionary = {}
var _now: Dictionary = {}

func _init() -> void:
	process_physics_priority = -100 # before the Player, so simulated input lands the same frame

func _physics_process(_delta: float) -> void:
	_now = _queue
	_queue = {}

## sim helpers
func tap(action: StringName) -> void:
	_queue[action] = true

func press(action: StringName) -> void:
	_held[action] = true
	_queue[action] = true

func release(action: StringName) -> void:
	_held[action] = false

func just_pressed(action: StringName) -> bool:
	return _now.has(action) if simulated else Input.is_action_just_pressed(action)

func held(action: StringName) -> bool:
	return bool(_held.get(action, false)) if simulated else Input.is_action_pressed(action)

## x = right, y = back (same as Input.get_vector(left,right,forward,back))
func move() -> Vector2:
	return sim_move if simulated else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
