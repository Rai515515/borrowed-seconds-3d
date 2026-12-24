class_name HandGear
extends RefCounted
## The Debt Gauntlets and the Tick pistol (order book 5.2, 5.3) on a figure with the shared skeleton.
const GAUNTLETS := "res://assets/models/gauntlets/bs3d_weapon_gauntlets.glb"
const TICK := "res://assets/models/tick/bs3d_weapon_tick.glb"

## The gauntlets are modelled on the T-pose, so each part keeps its place there and then follows its own bone.
static func fists(visual: Node3D, skel: Skeleton3D) -> Array[BoneAttachment3D]:
	var out: Array[BoneAttachment3D] = []
	var src := (load(GAUNTLETS) as PackedScene).instantiate()
	var root := skel.get_parent() as Node3D
	var skel_in_model := skel.transform
	while root != null and root.get_parent() != visual:
		skel_in_model = root.transform * skel_in_model
		root = root.get_parent() as Node3D
	for side in ["R", "L"]:
		for part in [["gauntlet_hand_", "DEF-hand."], ["gauntlet_forearm_", "DEF-forearm."]]:
			var n := src.find_child(part[0] + side, true, false) as Node3D
			var bone := skel.find_bone(part[1] + side)
			var ba := BoneAttachment3D.new()
			skel.add_child(ba)
			ba.bone_name = part[1] + side
			var rest := skel_in_model * skel.get_bone_global_rest(bone)
			var at := n.transform
			n.get_parent().remove_child(n)
			n.owner = null
			ba.add_child(n)
			n.transform = rest.affine_inverse() * at
			out.append(ba)
	src.free()
	return out

static func tick() -> Node3D:
	var g := (load(TICK) as PackedScene).instantiate() as Node3D
	g.top_level = true
	for mi in g.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return g
