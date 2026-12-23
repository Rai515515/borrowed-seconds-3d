class_name CoatSprings
extends SpringBoneSimulator3D
## Lets the Debtor's coat tails swing on their own (art batch B1, IMPORT.md). Child of the Skeleton3D, added AFTER
## CoatFollow so it works on top of the thigh-driven top bones. Cosmetic only.
const CHAINS: Array[String] = ["coat.F.L", "coat.F.R", "coat.B.L", "coat.B.R"]
const STIFFNESS := 1.0
const DRAG := 0.4
const GRAVITY := 0.3
const TAIL_M := 0.14   # length of the simulated tail after the last bone

func _ready() -> void:
	var skel := get_skeleton()
	if skel == null:
		return
	setting_count = CHAINS.size()
	for i in CHAINS.size():
		set_root_bone_name(i, CHAINS[i] + "_1")
		set_end_bone_name(i, CHAINS[i] + "_3")
		set_extend_end_bone(i, true)
		set_end_bone_direction(i, SkeletonModifier3D.BONE_DIRECTION_FROM_PARENT)
		set_end_bone_length(i, TAIL_M)
		set_stiffness(i, STIFFNESS)
		set_drag(i, DRAG)
		set_gravity(i, GRAVITY)
		set_radius(i, 0.02)
		set_enable_all_child_collisions(i, true)
	for side: String in ["L", "R"]:
		_capsule(skel, "DEF-thigh." + side, 0.095)
		_capsule(skel, "DEF-shin." + side, 0.075)
	var hips := SpringBoneCollisionSphere3D.new()
	hips.radius = 0.17
	add_child(hips)
	hips.bone_name = "DEF-hips"

## Capsule along a leg bone (Godot bones point along their local +Y).
func _capsule(skel: Skeleton3D, bone_id: String, r: float) -> void:
	var b := skel.find_bone(bone_id)
	if b < 0 or skel.get_bone_children(b).is_empty():
		return
	var length := skel.get_bone_rest(skel.get_bone_children(b)[0]).origin.length()
	var c := SpringBoneCollisionCapsule3D.new()
	add_child(c)
	c.bone_name = bone_id
	c.radius = r
	c.height = length + r * 2.0
	c.position_offset = Vector3(0, length * 0.5, 0)
