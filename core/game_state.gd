extends Node
## Run state (paused, current mission). TODO: M3.
signal state_changed(new_state: StringName)
var state: StringName = &"boot"
func set_state(s: StringName) -> void:
	state = s
	state_changed.emit(s)
