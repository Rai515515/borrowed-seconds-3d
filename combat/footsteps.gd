class_name Footsteps
extends RefCounted
## Listens to the ankles of a figure: a foot that was up and comes down makes a step. Fits every clip and every speed by itself.
const UP := 0.21                  # ankle height over the sole, at size 1: higher = the foot is in the air
const DOWN := 0.155               # lower = it stands
const HEAR := 20.0                # further from the camera nobody listens
var skeleton: Skeleton3D
var root: Node3D
var kind: String                  # "ground" = what the street is made of here, or a sound name
var db: float
var made: int = 0
var _bones: Array[int] = []
var _up: Array[bool] = [false, false]
var _last: Vector3

func _init(sk: Skeleton3D, who: Node3D, what: String, volume: float = 0.0) -> void:
	skeleton = sk
	root = who
	kind = what
	db = volume
	if sk != null:
		_bones = [sk.find_bone("DEF-foot.L"), sk.find_bone("DEF-foot.R")]
	_last = who.global_position if who.is_inside_tree() else Vector3.ZERO

func tick(delta: float) -> void:
	if skeleton == null or _bones[0] < 0 or _bones[1] < 0 or delta <= 0.0:
		return
	var here := root.global_position
	var speed := Vector2(here.x - _last.x, here.z - _last.z).length() / delta
	var still := absf(here.y - _last.y) / delta < 2.5            # not in a jump
	_last = here
	var cam := root.get_viewport().get_camera_3d()
	if cam != null and cam.global_position.distance_squared_to(here) > HEAR * HEAR:
		return
	var size := skeleton.global_basis.get_scale().y
	for i in 2:
		var y := ((skeleton.global_transform * skeleton.get_bone_global_pose(_bones[i])).origin.y - here.y) / size
		if y > UP:
			_up[i] = true
		elif y < DOWN and _up[i]:
			_up[i] = false
			if speed > 0.7 and speed < 25.0 and still:
				made += 1
				Sfx.play(root.get_tree().current_scene, "step_" + Sfx.ground if kind == "ground" else kind, here, db)
