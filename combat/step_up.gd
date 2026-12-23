class_name StepUp
extends RefCounted
## Lets a walking body climb kerbs and low steps instead of stopping dead at them. Call just before move_and_slide().
const MAX := 0.35

static func assist(b: CharacterBody3D, delta: float) -> void:
	var h := Vector3(b.velocity.x, 0, b.velocity.z)
	if not b.is_on_floor() or b.velocity.y > 0.5 or h.length() < 0.5:
		return
	var motion := h * delta
	if not b.test_move(b.global_transform, motion):
		return
	var dir := h.normalized()
	var probe := b.global_position + dir * 0.5 + Vector3(0, MAX + 0.05, 0)
	var q := PhysicsRayQueryParameters3D.create(probe, probe + Vector3.DOWN * (MAX + 0.1), b.collision_mask)
	var hit := b.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or (hit["normal"] as Vector3).y < 0.7:
		return
	var rise: float = (hit["position"] as Vector3).y - b.global_position.y
	if rise < 0.03 or rise > MAX:
		return
	var up := Vector3(0, rise + 0.02, 0)
	if b.test_move(b.global_transform, up) or b.test_move(b.global_transform.translated(up), motion + dir * 0.05):
		return
	b.global_position += up
