class_name Orb
extends Node3D
## Slow homing shot. Slash it just before it arrives (last 0.15 s) and it flies back at whoever fired it.
const SPEED := 7.0
const HOMING := 0.524          # 30 deg/s
const HOMING_S := 1.0
const RETURN_REACH := 1.9      # from the chest: about 0.15 s of flight plus the body
const RETURN_DAMAGE := 30.0
static var cap: int = 12
var dir: Vector3
var speed: float = SPEED
var homing: float = HOMING
var move: MoveData
var source: Node3D
var returned: bool = false
var lobbed: bool = false      # thrown at somebody on a ledge: starts under the edge, so walls near the thrower do not count
var t: float = 0.0
var spin: bool = true
var _mi: MeshInstance3D
static var _mats: Dictionary = {}

static func _material(c: Color, key: String = "") -> StandardMaterial3D:
	if key == "":
		key = c.to_html(false)
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 3.0
		_mats[key] = m
	return _mats[key]

static func spawn(parent: Node, pos: Vector3, direction: Vector3, m: MoveData, from: Node3D) -> Orb:
	var o := Orb.new()
	o.dir = direction
	o.move = m
	o.source = from
	parent.add_child(o)
	o.global_position = pos
	return o

func _ready() -> void:
	add_to_group("orbs")
	_mi = MeshInstance3D.new()
	_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mi)
	set_model("orb")

## "orb" (Pinger), "clock_hand" (the Collector), "coin" (the Pawnbroker). Models point along +Z (Blender -Y).
static var _coin_mat: StandardMaterial3D

func set_model(what: String) -> void:
	_mi.mesh = ModelMesh.get_mesh("res://assets/models/fx/bs3d_fx_%s.glb" % what)
	spin = what != "clock_hand"
	if what == "coin":              # gold on a dark floor: it has to shine to be seen in time
		if _coin_mat == null:
			_coin_mat = StandardMaterial3D.new()
			_coin_mat.albedo_color = Color(1.0, 0.75, 0.25)
			_coin_mat.metallic = 0.3
			_coin_mat.roughness = 0.4
			_coin_mat.emission_enabled = true
			_coin_mat.emission = Color(1.0, 0.66, 0.18)
			_coin_mat.emission_energy_multiplier = 1.6
		_mi.material_override = _coin_mat
	if not spin and dir.length() > 0.01:
		_mi.look_at_from_position(Vector3.ZERO, -dir, Vector3.UP)

func _physics_process(delta: float) -> void:
	var dt := delta * TimeDebt.world_scale
	t += dt
	if spin:
		_mi.rotate_y(9.0 * dt)
	var player := get_tree().get_first_node_in_group("player") as Player
	if returned:
		if source == null or not is_instance_valid(source) or not source.is_alive():
			queue_free()
			return
		var to_src := source.global_position + Vector3(0, 0.95, 0) - global_position
		global_position += to_src.normalized() * SPEED * 2.2 * dt
		if to_src.length() < 0.7:
			var i := HitInfo.new()
			i.damage = RETURN_DAMAGE
			i.hitstop_s = 0.08
			i.heavy = true
			i.move_id = &"orb_return"
			i.source = player
			source.receive_hit(i)
			queue_free()
		elif t > 6.0:
			queue_free()
		return
	if player == null:
		queue_free()
		return
	var chest := player.global_position + Vector3(0, 1.0, 0)
	var to := chest - global_position
	if t < HOMING_S and to.length() > 0.1:
		var want := to.normalized()
		var ang := dir.angle_to(want)
		if ang > 0.001:
			dir = dir.slerp(want, minf(homing * dt / ang, 1.0)).normalized()
	var next := global_position + dir * speed * dt
	if not lobbed or t > 0.6:
		var wall := PhysicsRayQueryParameters3D.create(global_position, next, CombatConsts.L_WORLD)
		if not get_world_3d().direct_space_state.intersect_ray(wall).is_empty():
			HitSpark.spawn(get_tree().current_scene, global_position, Color(1.0, 0.5, 0.4))
			queue_free()
			return
	global_position = next
	to = chest - global_position
	var flat := Vector3(to.x, 0, to.z)
	if player.state_name == &"attack" and player.hitbox.active and to.length() <= RETURN_REACH and player.facing.dot(-flat.normalized()) > 0.2:
		_return(player)
		return
	if to.length() < 0.55:
		var info := HitInfo.new()
		info.damage = move.damage * (float(source.get("dmg_mult")) if is_instance_valid(source) and source is Clocker else 1.0)
		info.knockback = Vector3(dir.x, 0, dir.z).normalized() * 3.0
		info.hitstop_s = move.hitstop_s
		info.move_id = move.id
		info.source = source if is_instance_valid(source) else null
		var hit_landed := player.receive_hit(info)
		if hit_landed and source != null and is_instance_valid(source) and source.has_method("on_player_hit"):
			source.on_player_hit()
		if hit_landed or not player.is_invulnerable():
			queue_free()
	elif t > 6.0 or global_position.y < -1.0:
		queue_free()

func _return(player: Player) -> void:
	returned = true
	t = 0.0
	_mi.material_override = _material(Color(0.2, 1.0, 1.0), "_returned")
	PopText.spawn(get_tree().current_scene, global_position + Vector3(0, 0.4, 0), "RETURNED", Color(0.3, 1.0, 1.0))
	Events.orb_returned.emit()
	StyleMeter.add_bonus(40.0)
	player.hits_landed += 1
