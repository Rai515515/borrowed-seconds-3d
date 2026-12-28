extends SkeletonModifier3D
## Film-local reach: layer a gentle upper arm/elbow gesture over the supplied seated animation.
var target := Vector3.ZERO
func _process_modification() -> void:
	if influence <= 0.001: return
	var sk := get_skeleton()
	if sk == null: return
	var shoulder := sk.find_bone("DEF-upper_arm.R")
	var elbow := sk.find_bone("DEF-forearm.R")
	var hand := sk.find_bone("DEF-hand.R")
	if mini(shoulder,mini(elbow,hand)) < 0: return
	var to := sk.to_local(target)
	_turn(sk,shoulder,elbow,to,0.92)
	_turn(sk,elbow,hand,to,0.78)
func _turn(sk: Skeleton3D, bone: int, child: int, aim: Vector3, cap: float) -> void:
	var pose := sk.get_bone_global_pose(bone)
	var a := sk.get_bone_global_pose(child).origin - pose.origin
	var b := aim - pose.origin
	if a.length_squared() < 0.0001 or b.length_squared() < 0.0001: return
	var q := Quaternion(a.normalized(),b.normalized())
	q = Quaternion.IDENTITY.slerp(q,minf(1.0,cap/maxf(q.get_angle(),0.001)))
	pose.basis = Basis(q) * pose.basis
	sk.set_bone_global_pose(bone,pose)
