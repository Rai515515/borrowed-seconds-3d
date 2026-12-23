class_name TimeGate
extends Node3D
## A sheet of stopped time across an opening. Solid, unless you dodge into it with the Rewind Dash (from Mission 3).
signal refused            # walked into it without the Rewind Dash
const W := 4.0
const H := 3.6
var body: StaticBody3D
var film: MeshInstance3D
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
	film = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(W, H, 0.06)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.2, 0.9, 1.0, 0.45)
	bm.material = m
	film.mesh = bm
	film.position.y = H * 0.5
	film.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(film)

func _physics_process(delta: float) -> void:
	_t += delta
	_hint_t = maxf(_hint_t - delta, 0.0)
	(film.mesh as BoxMesh).material.albedo_color.a = 0.40 + 0.08 * sin(_t * 3.0)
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
