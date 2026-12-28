extends Node3D
var sky := Color(0.40, 0.54, 0.59)
## Memory 2: the girl on the ledge (order 7.1), laughing over her shoulder.
func _ready() -> void:
	var young_mara := figure("res://assets/models/vignettes/bs3d_npc_memory_girl.glb", &"B3_Rooftop_Laugh", Vector3(0, 0.596, -1.83), PI)
	young_mara.scale = Vector3.ONE * 0.76
	add_child(young_mara)

static func figure(path: String, clip: StringName, at: Vector3, yaw: float) -> Node3D:
	var n := (load(path) as PackedScene).instantiate() as Node3D
	var ap := AnimationPlayer.new()
	n.add_child(ap)
	ap.add_animation_library(&"", load("res://assets/models/b3_library.res") as AnimationLibrary)
	n.position = at
	n.rotation.y = yaw
	n.ready.connect(func() -> void: ap.play(clip))
	return n
