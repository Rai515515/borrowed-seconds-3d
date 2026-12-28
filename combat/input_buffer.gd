class_name InputBuffer
extends RefCounted
## Remembers presses for `window` seconds so early inputs still count.
var window: float = CombatConsts.INPUT_BUFFER_S
var attack_window: float = -1.0 # player-only override, generic buffer unchanged
var _pressed: Dictionary = {}

func push(action: StringName, now: float) -> void:
	_pressed[action] = now

func has(action: StringName, now: float) -> bool:
	var seconds := attack_window if action == &"attack" and attack_window > 0.0 else window
	return _pressed.has(action) and now - float(_pressed[action]) <= seconds

func consume(action: StringName, now: float) -> bool:
	if has(action, now):
		_pressed.erase(action)
		return true
	return false

func clear() -> void:
	_pressed.clear()
