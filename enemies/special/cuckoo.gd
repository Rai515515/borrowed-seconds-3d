class_name Cuckoo
extends Pinger
## Flying cuckoo clock: gets above you and drops a bomb. The ring on the floor is where it lands, a second later.
const BOMB_RADIUS := 2.2

func bomb(move: MoveData) -> void:
	var p := get_player()
	if p == null:
		return
	orbs_fired += 1
	var at := Vector3(p.global_position.x, floor_y, p.global_position.z) + Vector3(p.velocity.x, 0, p.velocity.z) * 0.25
	var b := CuckooBomb.new()
	b.move = move
	b.source = self
	get_tree().current_scene.add_child(b)
	b.drop(global_position + Vector3(0, 0.6, 0), at, BOMB_RADIUS)

func _ready() -> void:
	super()
	if GearKit.own_model("cuckoo") != null:
		return
	# stand-in: a little wooden clock house round the drone
	for part in [[Vector3(0.62, 0.5, 0.42), Vector3(0, 0.02, 0.05), Color(0.34, 0.22, 0.14), 0.0], [Vector3(0.46, 0.46, 0.44), Vector3(0, 0.28, 0.05), Color(0.20, 0.42, 0.28), 0.0], [Vector3(1.5, 0.05, 0.3), Vector3(0, 0.1, 0.1), Color(0.20, 0.42, 0.28), 0.0], [Vector3(0.24, 0.24, 0.05), Vector3(0, 0.04, -0.18), Color(1.0, 0.7, 0.25), 2.0]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[0]
		var m := StandardMaterial3D.new()
		m.albedo_color = part[2]
		if part[3] > 0.0:
			m.emission_enabled = true
			m.emission = part[2]
			m.emission_energy_multiplier = part[3]
		bm.material = m
		mi.mesh = bm
		mi.position = part[1]
		if part[0] == Vector3(0.46, 0.46, 0.44):
			mi.rotation.z = PI / 4
		visual.add_child(mi)
