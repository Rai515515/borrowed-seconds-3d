class_name HitSpark
extends RefCounted
## Small one-shot spark burst.
static var max_alive: int = 200   # particles (web twin: 100)
static var amount_scale: float = 1.0
# TODO(sound): hit sound when a CC0 sfx lands in assets/third_party.
static func spawn(parent: Node, pos: Vector3, color: Color = Color(1.0, 0.9, 0.5), size: float = 1.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var n := maxi(int(14 * size * amount_scale), 3)
	var alive := int(parent.get_meta("sparks", 0))
	if alive + n > max_alive:
		return
	parent.set_meta("sparks", alive + n)
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = 0.35
	p.one_shot = true
	p.explosiveness = 1.0
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3.UP
	mat.spread = 180.0
	mat.initial_velocity_min = 3.0
	mat.initial_velocity_max = 6.0 * size
	mat.gravity = Vector3(0, -9, 0)
	p.process_material = mat
	var sm := SphereMesh.new()
	sm.radius = 0.04 * size
	sm.height = 0.08 * size
	sm.radial_segments = 6
	sm.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = m
	p.draw_pass_1 = sm
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	# the timer lives inside the burst, so nothing is left dangling if the whole scene goes away first
	p.tree_exiting.connect(func() -> void:
		parent.set_meta("sparks", maxi(int(parent.get_meta("sparks", 0)) - n, 0)))
	var t := Timer.new()
	t.one_shot = true
	t.autostart = true
	t.wait_time = 0.8
	t.timeout.connect(p.queue_free)
	p.add_child(t)
