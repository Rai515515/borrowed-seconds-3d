class_name CoatFollow
extends SkeletonModifier3D
## Drives the Debtor's 4 coat bones from the thigh bones so the coat swings with the legs
## instead of cutting through them. Child of the Skeleton3D. Formula from the art pack (debtor/report.md).
## pairs: [coat bone, thigh bone, k]
@export var pairs: Array = [
	["coat.F.L", "DEF-thigh.L", 0.9],
	["coat.B.L", "DEF-thigh.L", 0.75],
	["coat.F.R", "DEF-thigh.R", 0.9],
	["coat.B.R", "DEF-thigh.R", 0.75],
]
var _idx: Array = []  # [coat_i, thigh_i, k]

func _ready() -> void:
	var skel := get_skeleton()
	if skel == null:
		return
	for p in pairs:
		var c := skel.find_bone(p[0])
		var t := skel.find_bone(p[1])
		if c >= 0 and t >= 0:
			_idx.append([c, t, float(p[2])])

func _process_modification() -> void:
	var skel := get_skeleton()
	if skel == null:
		return
	for e in _idx:
		var coat: int = e[0]
		var thigh: int = e[1]
		var d: Quaternion = skel.get_bone_pose_rotation(thigh) * skel.get_bone_rest(thigh).basis.get_rotation_quaternion().inverse()
		skel.set_bone_pose_rotation(coat, Quaternion.IDENTITY.slerp(d, e[2]) * skel.get_bone_rest(coat).basis.get_rotation_quaternion())
