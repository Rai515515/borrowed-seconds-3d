class_name HitRegistry
extends RefCounted
## One hit per target per swing: clear() at swing start.
var _seen: Dictionary = {}

func try_register(target: Object) -> bool:
	var id := target.get_instance_id()
	if _seen.has(id):
		return false
	_seen[id] = true
	return true

func count() -> int:
	return _seen.size()

func clear() -> void:
	_seen.clear()
