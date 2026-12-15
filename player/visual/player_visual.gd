class_name PlayerVisual
extends Node3D
## Visual wrapper: swap `model` (same skeleton + UAL clips) to change the look, no code changes.
## Also owns anim playback, hit-stop pausing, white flash and telegraph glow.
@export var model: PackedScene = preload("res://assets/third_party/quaternius_ual/ual1.glb")
## Quaternius rigs face +Z; the game's forward is -Z.
@export var yaw_offset: float = PI
## alpha 0 = keep the model's own look
@export var tint: Color = Color(1, 1, 1, 0)

var anim: AnimationPlayer
var _meshes: Array[MeshInstance3D] = []
var _overlay: StandardMaterial3D
var _flash_left: float = 0.0
var _flash_color: Color = Color.WHITE
var _glow: Color = Color(0, 0, 0, 0)
var _time: float = 0.0
var _frozen: bool = false
var _warned: Dictionary = {}

func _ready() -> void:
	var inst := model.instantiate() as Node3D
	inst.rotation.y = yaw_offset
	add_child(inst)
	anim = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_collect(inst)
	_overlay = StandardMaterial3D.new()
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if tint.a > 0.0:
		var t := StandardMaterial3D.new()
		t.albedo_color = Color(tint.r, tint.g, tint.b, 1.0)
		for m in _meshes:
			m.material_override = t

func _collect(n: Node) -> void:
	if n is MeshInstance3D:
		_meshes.append(n)
	for c in n.get_children():
		_collect(c)

func has_clip(clip: StringName) -> bool:
	return anim != null and anim.has_animation(clip)

func clip_length(clip: StringName) -> float:
	return anim.get_animation(clip).length if has_clip(clip) else 1.0

func play(clip: StringName, speed: float = 1.0, blend: float = 0.08) -> void:
	if anim == null:
		return
	var n := clip
	if not has_clip(n):
		if not _warned.has(clip):
			_warned[clip] = true
			push_warning("PlayerVisual: clip '%s' missing, using Idle" % clip)
		n = &"Idle"
	var looping := anim.get_animation(n).loop_mode != Animation.LOOP_NONE
	if looping and anim.current_animation == n and anim.is_playing():
		anim.speed_scale = 0.0 if _frozen else 1.0
		return
	anim.stop()
	anim.play(n, blend, speed)
	anim.speed_scale = 0.0 if _frozen else 1.0

## Play a clip squeezed/stretched to take `duration` seconds.
func play_fit(clip: StringName, duration: float, blend: float = 0.05) -> void:
	var length := clip_length(clip if has_clip(clip) else &"Idle")
	play(clip, clampf(length / maxf(duration, 0.05), 0.4, 4.0), blend)

func set_frozen(on: bool) -> void:
	_frozen = on
	if anim != null:
		anim.speed_scale = 0.0 if on else 1.0

func flash(duration: float = 0.1, color: Color = Color.WHITE) -> void:
	_flash_left = duration
	_flash_color = color

## Telegraph glow; pass alpha 0 to clear.
func set_glow(color: Color) -> void:
	_glow = color

func _process(delta: float) -> void:
	_time += delta
	_flash_left = maxf(_flash_left - delta, 0.0)
	var c := Color(0, 0, 0, 0)
	if _flash_left > 0.0:
		c = Color(_flash_color.r, _flash_color.g, _flash_color.b, 0.85)
	elif _glow.a > 0.0:
		c = Color(_glow.r, _glow.g, _glow.b, _glow.a * (0.65 + 0.35 * sin(_time * 24.0)))
	_overlay.albedo_color = c
	var mat: Material = _overlay if c.a > 0.01 else null
	for m in _meshes:
		m.material_overlay = mat
