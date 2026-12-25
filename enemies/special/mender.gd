class_name Mender
extends Clocker
## Keeps out of reach and repairs the others: every few seconds the hurt friend nearest to death gets a fifth of its
## health back. Any hit on the Mender stops the repair. Kill it first.
const EVERY := 4.5
const REACH := 13.0
const CAST_S := 1.1
const PART := 0.22
var heals: int = 0
var _wait: float = 3.0
var _cast: float = -1.0
var _mate: Clocker
var _beam: MeshInstance3D

func _ready() -> void:
	super()
	_beam = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 0.05, 1.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.3, 1.0, 0.6)
	bm.material = m
	_beam.mesh = bm
	_beam.top_level = true
	_beam.visible = false
	add_child(_beam)

func _pick() -> Clocker:
	var best: Clocker = null
	var low := 0.92
	for n in get_tree().get_nodes_in_group("clockers"):
		var c := n as Clocker
		if c == null or c == self or c is Collector or c is Mender or not c.is_alive() or c.global_position.distance_to(global_position) > REACH:
			continue
		var k := c.health.current / c.health.max_health
		if k < low:
			low = k
			best = c
	return best

func _physics_process(delta: float) -> void:
	super(delta)
	if frozen or not is_alive():
		_beam.visible = false
		return
	if state_name != &"circle":
		_stop()
		return
	_wait -= dt
	if _cast < 0.0 and _wait <= 0.0:
		_mate = _pick()
		_wait = 0.6
		if _mate != null:
			_cast = 0.0
			Sfx.play(get_tree().current_scene, "orb", global_position)
	if _cast >= 0.0:
		if not is_instance_valid(_mate) or not _mate.is_alive():
			_stop()
			return
		_cast += dt
		visual.set_glow(Color(0.2, 1.0, 0.5, 0.25))
		var a := global_position + Vector3(0, 1.4, 0)
		var b := _mate.global_position + Vector3(0, 1.0, 0)
		if a.distance_to(b) > 0.2:
			_beam.visible = true
			_beam.look_at_from_position((a + b) * 0.5, b, Vector3.UP)
			_beam.scale.z = a.distance_to(b)
		if _cast >= CAST_S:
			_mate.health.current = minf(_mate.health.current + _mate.health.max_health * PART, _mate.health.max_health)
			_mate.visual.flash(0.3, Color(0.3, 1.0, 0.5, 0.7))
			PopText.spawn(get_tree().current_scene, b + Vector3(0, 1.0, 0), "REPAIRED", Color(0.3, 1.0, 0.55))
			heals += 1
			_stop()
			_wait = EVERY

func _stop() -> void:
	if _cast >= 0.0:
		_cast = -1.0
		_wait = 2.0
		visual.set_glow(Color(0, 0, 0, 0))
	_beam.visible = false

func receive_hit(info: HitInfo) -> bool:
	_stop()
	return super(info)
