class_name MissionTarget
extends Node3D
## Something in the level the player breaks: a ledger relay, a repossession pod or a cracked wall.
## Stand-in shapes until the final models arrive (order book 5.4, 5.6, 5.7); swap them in _look() / _broken_look().
signal broken(target: MissionTarget)
const HP := {"relay": 150.0, "pod": 170.0, "wall": 90.0}
const SIZE := {"relay": Vector3(1.4, 2.4, 1.4), "pod": Vector3(1.4, 2.5, 1.4), "wall": Vector3(4.0, 3.6, 0.4)}
var kind: String = "relay"
var inside: Node3D            # pod: who is locked in
var health: HealthComponent
var _done: bool = false
var _look_n: Node3D
var _solid: StaticBody3D

static func make(what: String, parent: Node3D, at: Node3D) -> MissionTarget:
	var t := MissionTarget.new()
	t.kind = what
	t.name = String(at.name) + "_target"
	parent.add_child(t)
	t.global_position = at.global_position
	t.rotation.y = at.rotation.y
	return t

func _ready() -> void:
	var size: Vector3 = SIZE[kind]
	if kind != "wall":
		add_to_group("targetable")      # walls are found by hitting them, not by lock-on
	health = HealthComponent.new()
	health.name = "Health"
	health.max_health = HP[kind]
	add_child(health)
	var hb := HurtboxComponent.new()
	hb.collision_layer = CombatConsts.L_ENEMY_HURT
	hb.collision_mask = 0
	hb.entity = self
	hb.add_child(_shape(size + Vector3(0.2, 0, 0.3)))
	add_child(hb)
	_solid = StaticBody3D.new()
	_solid.collision_layer = CombatConsts.L_WORLD | (CameraRig.CAMERA_BLOCK if kind == "wall" else 0)
	_solid.add_child(_shape(size))
	add_child(_solid)
	_look()

func _shape(size: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position.y = size.y * 0.5
	return cs

func is_alive() -> bool:
	return not _done

func receive_hit(info: HitInfo) -> bool:
	if _done:
		return false
	health.damage(info.damage)
	var side := info.source.global_position - global_position if is_instance_valid(info.source) else Vector3.FORWARD
	side.y = 0
	HitSpark.spawn(get_tree().current_scene, global_position + side.normalized() * 0.7 + Vector3(0, 1.2, 0), Color(1.0, 0.4, 0.9) if kind == "relay" else Color(1.0, 0.75, 0.3), 1.5)
	_look_n.scale = Vector3(1.05, 0.97, 1.05)
	create_tween().tween_property(_look_n, "scale", Vector3.ONE, 0.12)
	if health.is_dead():
		_break()
	return true

func _break() -> void:
	_done = true
	remove_from_group("targetable")
	for c in get_children():
		if c is HurtboxComponent:
			c.queue_free()
	_solid.queue_free()
	_look_n.queue_free()
	_broken_look()
	for i in 3:
		HitSpark.spawn(get_tree().current_scene, global_position + Vector3(0, 0.5 + i * 0.7, 0), Color(1.0, 0.8, 0.4), 2.2)
	Sfx.play(get_tree().current_scene, "break")
	Events.camera_shake_requested.emit(0.18, 0.3)
	broken.emit(self)

# ---------- stand-in looks ----------
func _part(root: Node3D, size: Vector3, pos: Vector3, col: Color, glow: float = 0.0, tilt: float = 0.0) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.6
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	bm.material = m
	mi.mesh = bm
	root.add_child(mi)
	mi.position = pos
	mi.rotation.z = tilt

func _look() -> void:
	_look_n = Node3D.new()
	add_child(_look_n)
	match kind:
		"relay":
			_part(_look_n, Vector3(1.4, 0.3, 1.4), Vector3(0, 0.15, 0), Color(0.2, 0.22, 0.28))
			_part(_look_n, Vector3(0.9, 1.5, 0.7), Vector3(0, 1.05, 0), Color(0.3, 0.24, 0.16))
			_part(_look_n, Vector3(0.6, 0.6, 0.76), Vector3(0, 1.4, 0), Color(1.0, 0.2, 0.75), 2.5)
			_part(_look_n, Vector3(0.12, 0.5, 0.76), Vector3(0, 0.75, 0), Color(1.0, 0.2, 0.75), 2.5)
			_part(_look_n, Vector3(1.3, 0.08, 0.08), Vector3(0, 2.0, 0), Color(0.5, 0.55, 0.6))
			_part(_look_n, Vector3(0.08, 0.6, 0.08), Vector3(0, 2.1, 0), Color(0.5, 0.55, 0.6))
		"pod":
			_part(_look_n, Vector3(1.4, 0.35, 1.4), Vector3(0, 0.17, 0), Color(0.28, 0.3, 0.34))
			_part(_look_n, Vector3(1.4, 0.4, 1.4), Vector3(0, 2.3, 0), Color(0.28, 0.3, 0.34))
			for c in [Vector2(-0.62, -0.62), Vector2(0.62, -0.62), Vector2(-0.62, 0.62), Vector2(0.62, 0.62)]:
				_part(_look_n, Vector3(0.14, 1.8, 0.14), Vector3(c.x, 1.2, c.y), Color(1.0, 0.7, 0.2), 1.6)
		"wall":
			_part(_look_n, Vector3(4.0, 3.6, 0.4), Vector3(0, 1.8, 0), Color(0.36, 0.24, 0.24))
			for k in 5:
				_part(_look_n, Vector3(0.09, 1.3, 0.46), Vector3(-0.9 + k * 0.45, 1.6 + 0.35 * (k % 2), 0), Color(1.0, 0.25, 0.7), 1.8, 0.7 if k % 2 == 0 else -0.6)

func _broken_look() -> void:
	if kind == "pod":
		_part(self, Vector3(1.4, 0.2, 1.4), Vector3(0, 0.1, 0), Color(0.28, 0.3, 0.34))
		return
	var wide: float = SIZE[kind].x
	for k in 5:
		_part(self, Vector3(0.5, 0.14, 0.4), Vector3((k / 4.0 - 0.5) * wide * 0.9, 0.07, 0.25 * (k % 2)), Color(0.25, 0.23, 0.26), 0.0, 0.12 * (k - 2))
