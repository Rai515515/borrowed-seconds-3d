class_name HitSpark
extends RefCounted
## Small one-shot spark burst. Pooled: shared meshes/materials/procs, up to POOL_MAX emitters per parent.
static var max_alive: int = 200   # particles (web twin: 100)
static var amount_scale: float = 1.0
const POOL_MAX := 12
const LIFE := 0.35
static var _meshes: Dictionary = {}
static var _mats: Dictionary = {}
static var _procs: Dictionary = {}
# TODO(sound): hit sound when a CC0 sfx lands in assets/third_party.

static func spawn(parent: Node, pos: Vector3, color: Color = Color(1.0, 0.9, 0.5), size: float = 1.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var n := maxi(int(14 * size * amount_scale), 3)
	var pool: Array = parent.get_meta("spark_pool", [])
	if pool.is_empty():
		parent.set_meta("spark_pool", pool)
	# game clock, not wall clock: each new or restarted emitter draws from the global RNG, so reuse must not depend on machine speed
	var now := Engine.get_physics_frames() * 1000 / Engine.physics_ticks_per_second
	var free: GPUParticles3D = null
	for p in pool:
		var busy: int = p.get_meta("busy_until", 0)
		if busy <= now:
			if free == null:
				free = p
			if p.get_meta("counted", false):
				p.set_meta("counted", false)
				parent.set_meta("sparks", maxi(int(parent.get_meta("sparks", 0)) - int(p.get_meta("count", 0)), 0))
	if free == null and pool.size() < POOL_MAX:
		free = GPUParticles3D.new()
		free.lifetime = LIFE
		free.one_shot = true
		free.explosiveness = 1.0
		free.emitting = false
		parent.add_child(free)
		pool.append(free)
	if free == null:
		for p in pool:
			if free == null or int(p.get_meta("busy_until", 0)) < int(free.get_meta("busy_until", 0)):
				free = p
	if free.get_meta("counted", false):
		free.set_meta("counted", false)
		parent.set_meta("sparks", maxi(int(parent.get_meta("sparks", 0)) - int(free.get_meta("count", 0)), 0))
	var alive := int(parent.get_meta("sparks", 0))
	if alive + n > max_alive:
		return
	parent.set_meta("sparks", alive + n)
	free.set_meta("counted", true)
	free.set_meta("count", n)
	free.set_meta("busy_until", now + int(LIFE * 1000.0) + 350)
	var sz := snappedf(size, 0.25)
	var key := "%0.2f" % sz
	if not _meshes.has(key):
		var sm := SphereMesh.new()
		sm.radius = 0.04 * sz
		sm.height = 0.08 * sz
		sm.radial_segments = 6
		sm.rings = 3
		_meshes[key] = sm
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3.UP
		pm.spread = 180.0
		pm.initial_velocity_min = 3.0
		pm.initial_velocity_max = 6.0 * sz
		pm.gravity = Vector3(0, -9, 0)
		_procs[key] = pm
	var ckey := color.to_html(false)
	if not _mats.has(ckey):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mats[ckey] = m
	free.draw_pass_1 = _meshes[key]
	free.process_material = _procs[key]
	free.material_override = _mats[ckey]
	free.amount = n
	free.global_position = pos
	free.emitting = true
	free.restart()
