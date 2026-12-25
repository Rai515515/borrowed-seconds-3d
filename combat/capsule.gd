class_name TimeCapsule
extends Node3D
## The time-capsule crate: three sword or Tick hits, drops "Rush Hour". One per arena.
const MODEL := "res://assets/models/props/bs3d_prop_time_capsule.glb"
var hits_left: int = 3
var body: MeshInstance3D

func _ready() -> void:
	body = MeshInstance3D.new()
	body.mesh = ModelMesh.get_mesh(MODEL, "capsule_whole")
	add_child(body)
	var hb := HurtboxComponent.new()
	hb.collision_layer = CombatConsts.L_ENEMY_HURT
	hb.collision_mask = 0
	hb.entity = self
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.8, 1.2, 0.8)
	cs.shape = bs
	cs.position.y = 0.6
	hb.add_child(cs)
	add_child(hb)

func receive_hit(_info: HitInfo) -> bool:
	if hits_left <= 0:
		return false
	hits_left -= 1
	HitSpark.spawn(get_tree().current_scene, global_position + Vector3(0, 0.8, 0), Color(1.0, 0.7, 0.2))
	body.scale = Vector3.ONE * 1.25
	create_tween().tween_property(body, "scale", Vector3.ONE, 0.15)
	if hits_left == 0:
		Pickup.spawn(get_parent(), global_position, "rush")
		Sfx.play(get_tree().current_scene, "break", global_position)
		body.mesh = ModelMesh.get_mesh(MODEL, "capsule_broken")   # the wreck stays until the next arena
		for c in find_children("*", "HurtboxComponent", true, false):
			c.queue_free()
	return true
