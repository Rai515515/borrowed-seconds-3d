class_name HubNpc
extends Node3D
## Night Market NPC figure (Draft 3). The pack glbs have no animation clips, so "idle" is a small
## code bob (breathing). The model faces +Z; face_point() turns it to look at a world point.
var model: Node3D
var shape: MeshInstance3D
var bob_amp: float = 0.012
var bob_speed: float = 1.5
var phase: float = 0.0
var _t: float = 0.0

static func spawn(kind: String) -> HubNpc:
	var n := HubNpc.new()
	var path := "res://assets/models/npc_%s/bs3d_npc_%s.glb" % [kind, kind]
	n.model = (load(path) as PackedScene).instantiate()
	n.add_child(n.model)
	var meshes := n.model.find_children("*", "MeshInstance3D", true, false)
	n.shape = (meshes[0] as MeshInstance3D) if not meshes.is_empty() else null
	n.name = "Npc_" + kind
	return n

## Multiply the `_body` surface colour (e.g. darker clerk, crowd variety).
func tint_body(mult: Color) -> void:
	if shape == null or shape.mesh == null:
		return
	for i in shape.mesh.get_surface_count():
		var mat := shape.mesh.surface_get_material(i) as StandardMaterial3D
		if mat == null or not mat.resource_name.to_lower().contains("body"):
			continue
		var m := mat.duplicate() as StandardMaterial3D
		m.albedo_color = m.albedo_color * mult
		shape.set_surface_override_material(i, m)

func face_point(p: Vector3) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() < 0.05:
		return
	rotation.y = atan2(d.x, d.z)

func _process(delta: float) -> void:
	_t += delta * bob_speed
	if model != null:
		model.position.y = sin(_t + phase) * bob_amp
