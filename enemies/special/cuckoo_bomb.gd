class_name CuckooBomb
extends Node3D
## Falls for FALL_S onto a marked spot and hits whoever stands there.
const FALL_S := 1.0
var move: MoveData
var source: Clocker
var t: float = 0.0
var from: Vector3
var to: Vector3
var radius: float = 2.0

func drop(a: Vector3, b: Vector3, r: float) -> void:
	add_to_group("orbs")
	from = a
	to = b
	radius = r
	var mi := MeshInstance3D.new()
	mi.mesh = ModelMesh.get_mesh("res://assets/models/fx/bs3d_fx_orb.glb")
	mi.scale = Vector3.ONE * 1.3
	add_child(mi)
	global_position = a
	FloorMark.circle(get_parent(), b, r, Color(1.0, 0.65, 0.2), FALL_S)

func _physics_process(delta: float) -> void:
	t += delta * TimeDebt.world_scale
	var k := clampf(t / FALL_S, 0.0, 1.0)
	global_position = from.lerp(to, k) + Vector3(0, sin(k * PI) * 1.2, 0)
	rotate_y(delta * 8.0)
	if t < FALL_S:
		return
	HitSpark.spawn(get_parent(), to + Vector3(0, 0.4, 0), Color(1.0, 0.65, 0.2), 2.4)
	Sfx.play(get_parent(), "boom", global_position)
	if is_instance_valid(source) and source.is_alive():
		source.area_hit(move, to, radius)
	queue_free()
