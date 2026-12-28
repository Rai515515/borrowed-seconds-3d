class_name TickFx
extends RefCounted
## Tick pistol visuals: a 0.05 s muzzle flash and a thin tracer line. Emissive, unshaded, no particles.
## Reused low-cost beam of fictional time energy, one mesh per player.
static func make_beam() -> MeshInstance3D:
	var beam := MeshInstance3D.new()
	beam.name = "TickEnergyStream"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.035, 0.035, 1.0)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.36, 0.90, 0.96)
	material.emission_enabled = true
	material.emission = Color(0.18, 0.62, 0.72)
	material.emission_energy_multiplier = 0.8
	mesh.material = material
	beam.mesh = mesh
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.visible = false
	return beam

static func shot(parent: Node, from: Vector3, to: Vector3) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.5, 1.0, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.3, 0.95, 1.0)
	mat.emission_energy_multiplier = 1.0
	# muzzle flash
	var flash := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.3, 0.3)
	q.material = mat
	flash.mesh = q
	var bb := StandardMaterial3D.new()
	bb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bb.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bb.albedo_color = Color(1.0, 0.95, 0.6)
	bb.emission_enabled = true
	bb.emission = Color(1.0, 0.85, 0.4)
	bb.emission_energy_multiplier = 1.4
	q.material = bb
	parent.add_child(flash)
	flash.global_position = from
	# tracer
	var dir := to - from
	var len := dir.length()
	if len > 0.1:
		var tr := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.025, 0.025, len)
		bm.material = mat
		tr.mesh = bm
		parent.add_child(tr)
		tr.global_position = from + dir * 0.5
		tr.look_at(to, Vector3.UP if absf(dir.normalized().y) < 0.99 else Vector3.RIGHT)
		parent.get_tree().create_timer(0.05).timeout.connect(tr.queue_free)
	parent.get_tree().create_timer(0.05).timeout.connect(flash.queue_free)
