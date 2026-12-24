class_name TimeGate
extends Node3D
## A sheet of stopped time across an opening. Solid, unless you dodge into it with the Rewind Dash (from Mission 3).
signal refused            # walked into it without the Rewind Dash
const W := 4.0
const H := 3.6
var body: StaticBody3D
var film: MeshInstance3D
var _film_mat: StandardMaterial3D
var player: Player
var locked: bool = false       # a fight is running: no hiding behind the film
var passed: bool = false
var _hint_t: float = 0.0
var _t: float = 0.0

func _ready() -> void:
	body = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(W, H, 0.3)
	cs.shape = bs
	cs.position.y = H * 0.5
	body.add_child(cs)
	add_child(body)
	var gate := (load("res://assets/models/props/bs3d_prop_time_gate.glb") as PackedScene).instantiate() as Node3D
	add_child(gate)
	film = gate.find_child("gate_film", true, false) as MeshInstance3D
	film.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_film_mat = StandardMaterial3D.new()
	_film_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_film_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_film_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_film_mat.albedo_color = Color(0.2, 0.9, 1.0, 0.45)
	film.material_override = _film_mat
	# the clock hands leave the corners open: a faint sheet shows that the whole opening is shut
	var rest := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(W, H)
	var rm := _film_mat.duplicate() as StandardMaterial3D
	rm.albedo_color.a = 0.14
	qm.material = rm
	rest.mesh = qm
	rest.position = Vector3(0, H * 0.5, -0.05)
	rest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rest)

func _physics_process(delta: float) -> void:
	_t += delta
	_hint_t = maxf(_hint_t - delta, 0.0)
	_film_mat.albedo_color.a = 0.40 + 0.08 * sin(_t * 3.0)
	if player == null:
		return
	var p := to_local(player.global_position)
	var near := absf(p.x) < W * 0.5 + 0.5 and absf(p.z) < 4.0 and p.y > -0.5 and p.y < H
	var through: bool = near and not locked and player.owns("rewind_dash") and player.state_name == &"dodge"
	var inside: bool = near and absf(p.z) < 0.6 and body.collision_layer == 0   # never shut on the player
	body.collision_layer = 0 if through or inside else CombatConsts.L_WORLD
	if inside:
		passed = true
	if near and absf(p.z) < 1.0 and not player.owns("rewind_dash") and _hint_t <= 0.0:
		_hint_t = 12.0
		refused.emit()
