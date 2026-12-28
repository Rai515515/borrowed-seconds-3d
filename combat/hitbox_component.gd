class_name HitboxComponent
extends Area3D
## Hits HurtboxComponents only while `active` (the move's active window). One hit per target per swing.
signal hit(target: Node, info: HitInfo)
var registry: HitRegistry = HitRegistry.new()
var info: HitInfo
var active: bool = false

func begin_swing(new_info: HitInfo) -> void:
	info = new_info
	registry.clear()

func set_active(on: bool) -> void:
	active = on

func _physics_process(_delta: float) -> void:
	if not active or info == null:
		return
	for area in get_overlapping_areas():
		var hurtbox := area as HurtboxComponent
		if hurtbox == null or hurtbox.entity == null:
			continue
		# Player cleaves and physical overlaps use the same visibility policy.
		if is_instance_valid(info.source) and info.source.has_method("can_hit_with_melee") and not info.source.can_hit_with_melee(hurtbox.entity):
			continue
		if not registry.try_register(hurtbox.entity):
			continue
		if hurtbox.receive_hit(info):
			hit.emit(hurtbox.entity, info)
