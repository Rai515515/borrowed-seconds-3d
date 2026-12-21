class_name Pickup
extends Node3D
## Drops: health shard, Second orb and the timed power-ups. 8 s life, pulled in from 3 m.
const LIFE := 8.0
const MAGNET := 3.0
const KINDS := {
	"health": {"color": Color(0.3, 1.0, 0.4), "time": 0.0, "name": "+12 HP"},
	"second": {"color": Color(0.2, 0.95, 1.0), "time": 0.0, "name": "+1 SECOND"},
	"rush": {"color": Color(1.0, 0.65, 0.1), "time": 12.0, "name": "RUSH HOUR"},
	"golden": {"color": Color(1.0, 0.85, 0.2), "time": 20.0, "name": "GOLDEN MINUTE"},
	"grace": {"color": Color(0.95, 0.95, 1.0), "time": 6.0, "name": "GRACE PERIOD"},
}
var kind: String = "health"
var t: float = 0.0
var mesh_i: MeshInstance3D

static func spawn(parent: Node, pos: Vector3, what: String) -> Pickup:
	var p := Pickup.new()
	p.kind = what
	parent.add_child(p)
	p.global_position = pos + Vector3(0, 0.7, 0)
	return p

func _ready() -> void:
	add_to_group("pickups")
	mesh_i = MeshInstance3D.new()
	var m: PrimitiveMesh
	if kind == "health" or kind == "rush":
		var pr := PrismMesh.new()
		pr.size = Vector3(0.22, 0.3, 0.09)
		m = pr
	else:
		var s := SphereMesh.new()
		s.radius = 0.12
		s.height = 0.24
		s.radial_segments = 8
		s.rings = 4
		m = s
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = KINDS[kind]["color"]
	mat.emission_enabled = true
	mat.emission = KINDS[kind]["color"]
	mat.emission_energy_multiplier = 2.0
	m.material = mat
	mesh_i.mesh = m
	add_child(mesh_i)

func _physics_process(delta: float) -> void:
	t += delta
	mesh_i.rotate_y(3.0 * delta)
	mesh_i.position.y = sin(t * 4.0) * 0.1
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null and p.state_name != &"dead":
		var to := p.global_position + Vector3(0, 0.9, 0) - global_position
		var flat := Vector2(to.x, to.z).length()
		if flat < MAGNET and t > 0.4:
			global_position += to.normalized() * 9.0 * delta
		if flat < 0.6:
			Loot.current.collect(kind)
			queue_free()
			return
	if t >= LIFE:
		queue_free()
