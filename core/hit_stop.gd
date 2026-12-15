extends Node
## Per-entity freeze (never Engine.time_scale). A target needs set_frozen(bool).
var _until: Dictionary = {}
var _clock: float = 0.0

func request(target: Object, duration: float) -> void:
	if target == null or duration <= 0.0 or not target.has_method("set_frozen"):
		return
	var id := target.get_instance_id()
	_until[id] = maxf(float(_until.get(id, 0.0)), _clock + duration)
	target.set_frozen(true)

func _process(delta: float) -> void:
	_clock += delta
	for id in _until.keys():
		var obj := instance_from_id(id)
		if obj == null:
			_until.erase(id)
		elif _clock >= float(_until[id]):
			obj.set_frozen(false)
			_until.erase(id)
