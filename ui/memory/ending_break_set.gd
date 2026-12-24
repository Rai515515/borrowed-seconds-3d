extends Node3D
## Ending "Break the clock": the tower's great clock bursts (order 7.5), the pieces hang in the air like time itself.
const HOLD_S := 3.0
var shards: Array = []        # [node, velocity, spin]
var t := 0.0

func _ready() -> void:
	var face := get_parent().find_child("clock_face", true, false) as Node3D
	if face != null:
		face.visible = false
	var set_node := (load("res://assets/models/clock_tower/bs3d_env_ending_break.glb") as PackedScene).instantiate() as Node3D
	add_child(set_node)
	add_child(GreyLevel.clock_surround())
	(set_node.find_child("clock_face_whole", true, false) as Node3D).visible = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in range(1, 13):
		var s := set_node.find_child("clock_shard_%02d" % i, true, false) as Node3D
		var out := Vector3(s.position.x, s.position.y - 13.0, 0) * 0.35
		shards.append([s, out + Vector3(0, 0.4, rng.randf_range(2.5, 5.0)), Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))])
	var warm := OmniLight3D.new()
	warm.light_color = Color(1.0, 0.8, 0.5)
	warm.light_energy = 4.0
	warm.omni_range = 22.0
	add_child(warm)
	warm.position = Vector3(0, 9, -4)

func _process(delta: float) -> void:
	t += delta
	if t < HOLD_S:
		return
	var k := 1.0 if t < HOLD_S + 0.35 else 0.06      # a burst, then almost still
	for s in shards:
		(s[0] as Node3D).position += s[1] * delta * k * 2.0
		(s[0] as Node3D).rotation += s[2] * delta * k * 2.0
