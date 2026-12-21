class_name HubMara
extends Node3D
## A4: Mara v2 hologram in the hub (Art Pack 4a). bs3d_npc_mara.glb with shaders/hologram.gdshader
## as material_override on its single mesh (surfaces mara_body, mara_neon), UAL `Idle` clip at 0.6x,
## slow 0.08 m bob, turns to face the player within 6 m. State from TimeDebt.debt (half the credit
## line is the "noticed" line):
##   steady  = Debt below half the credit line (debt 0-4): solid cyan, calm
##   flicker = Debt from half up to the max (5-9): magenta, blinks out in bursts, glitching
##   silent  = Debt at the max (10): dark grey, head bowed, frozen, no bob
const MODEL_PATH := "res://assets/models/npc_mara/bs3d_npc_mara.glb"
const MaraRules := preload("res://levels/hub/mara_rules.gd")
const SHADER_PATH := "res://shaders/hologram.gdshader"
const LIBRARY_PATH := "res://assets/models/ual_library.res"
const CLIP := &"Idle"
const CLIP_SPEED := 0.6
const BOB_AMP := 0.08
const BOB_SPEED := 1.2
const FACE_RANGE := 6.0
const TURN_RATE := 4.0
const FLICKER_HZ := 8.0
const BURST_MIN := 0.3
const BURST_MAX := 0.8
const GAP_MIN := 0.25
const GAP_MAX := 1.1
const STATE_STEADY := &"steady"
const STATE_FLICKER := &"flicker"
const STATE_SILENT := &"silent"
## hologram.gdshader values per state (pack 4a IMPORT.md table)
const HOLO_STEADY := Color(0.10, 0.85, 1.0)
const HOLO_FLICKER := Color(1.0, 0.25, 0.85)
const HOLO_SILENT := Color(0.18, 0.22, 0.26)

var model: Node3D
var shape: MeshInstance3D
var anim: AnimationPlayer
var mat: ShaderMaterial
var state: StringName = STATE_STEADY
var facing_target: Vector3 = Vector3.ZERO   # used when the player is farther than FACE_RANGE
var _t: float = 0.0
var _bs_flicker: int = -1
var _bs_silent: int = -1
var _burst_left: float = 0.0
var _gap_left: float = 0.0
var _flicker_on: bool = false
var _flicker_toggle: float = 0.0
var _rng := RandomNumberGenerator.new()

func setup() -> void:
	_rng.randomize()
	model = (load(MODEL_PATH) as PackedScene).instantiate()
	add_child(model)
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	shape = (meshes[0] as MeshInstance3D) if not meshes.is_empty() else null
	mat = ShaderMaterial.new()
	mat.shader = load(SHADER_PATH)
	if shape != null and shape.mesh != null:
		shape.material_override = mat
		for i in shape.mesh.get_blend_shape_count():
			var n := String(shape.mesh.get_blend_shape_name(i))
			if n == "flicker":
				_bs_flicker = i
			elif n == "silent":
				_bs_silent = i
	anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim == null:
		anim = AnimationPlayer.new()
		anim.name = "Anim"
		model.add_child(anim)
		anim.add_animation_library(&"", load(LIBRARY_PATH))
	if anim.has_animation(CLIP):
		anim.play(CLIP)
		anim.speed_scale = CLIP_SPEED
	apply_state(STATE_STEADY, true)

## steady / flicker / silent from the current Debt (rule lives in mara_rules.gd so tests can run it).
static func state_for_debt(debt: float, credit_line: float) -> StringName:
	return MaraRules.state_for_debt(debt, credit_line)

func apply_state(s: StringName, force: bool = false) -> void:
	if s == state and not force:
		return
	state = s
	match s:
		STATE_STEADY:
			_resume_anim()
			mat.set_shader_parameter("holo_color", HOLO_STEADY)
			mat.set_shader_parameter("flicker", 0.12)
			mat.set_shader_parameter("glitch", 0.015)
			_set_blend(_bs_flicker, 0.0)
			_set_blend(_bs_silent, 0.0)
		STATE_FLICKER:
			mat.set_shader_parameter("holo_color", HOLO_FLICKER)
			mat.set_shader_parameter("flicker", 0.7)
			mat.set_shader_parameter("glitch", 0.06)
			_resume_anim()
			_set_blend(_bs_silent, 0.0)
			_set_blend(_bs_flicker, 0.0)
			_burst_left = 0.0
			_gap_left = _rng.randf_range(GAP_MIN, GAP_MAX)
			_flicker_on = false
		STATE_SILENT:
			mat.set_shader_parameter("holo_color", HOLO_SILENT)
			mat.set_shader_parameter("flicker", 0.0)
			mat.set_shader_parameter("glitch", 0.0)
			if anim != null:
				anim.speed_scale = 0.0   # frozen: she has gone quiet
			_set_blend(_bs_flicker, 0.0)
			_set_blend(_bs_silent, 1.0)

func _resume_anim() -> void:
	if shape != null:
		shape.visible = true
	if anim != null:
		anim.speed_scale = CLIP_SPEED

func _set_blend(i: int, v: float) -> void:
	if shape != null and i >= 0:
		shape.set_blend_shape_value(i, v)

func refresh_state() -> void:
	apply_state(state_for_debt(TimeDebt.debt, TimeDebt.credit_line))

func _process(delta: float) -> void:
	_t += delta
	if model != null:
		model.position.y = 0.0 if state == STATE_SILENT else sin(_t * BOB_SPEED) * BOB_AMP
	refresh_state()
	if state == STATE_FLICKER:
		if _burst_left > 0.0:
			_burst_left -= delta
			_flicker_toggle -= delta
			if _flicker_toggle <= 0.0:
				_flicker_toggle = 1.0 / FLICKER_HZ
				_flicker_on = not _flicker_on
				_set_blend(_bs_flicker, 1.0 if _flicker_on else 0.0)
				if shape != null:
					shape.visible = not _flicker_on
			if _burst_left <= 0.0:
				_flicker_on = false
				_set_blend(_bs_flicker, 0.0)
				if shape != null:
					shape.visible = true
				_gap_left = _rng.randf_range(GAP_MIN, GAP_MAX)
		else:
			_gap_left -= delta
			if _gap_left <= 0.0:
				_burst_left = _rng.randf_range(BURST_MIN, BURST_MAX)
				_flicker_toggle = 0.0
	# turn to the player within 6 m, else toward facing_target
	var target := facing_target
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl != null and global_position.distance_to(pl.global_position) <= FACE_RANGE:
		target = pl.global_position
	var d := target - global_position
	if Vector2(d.x, d.z).length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 1.0 - exp(-TURN_RATE * delta))
