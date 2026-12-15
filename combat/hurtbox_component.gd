class_name HurtboxComponent
extends Area3D
## Forwards hits to its entity's receive_hit(info) -> bool (true = the hit landed).
var entity: Node

func _ready() -> void:
	if entity == null:
		entity = get_parent()

func receive_hit(info: HitInfo) -> bool:
	if entity != null and entity.has_method("receive_hit"):
		return entity.receive_hit(info)
	return false
