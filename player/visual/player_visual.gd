class_name PlayerVisual
extends Node3D
## Visual wrapper: swap `model` (same skeleton + UAL clips) to change the look, no code changes.
## Also owns anim playback, hit-stop pausing, white flash and telegraph glow.
@export var model: PackedScene = preload("res://assets/models/debtor/bs3d_hero_debtor.glb")
## Shared UAL clips, used when the model has no AnimationPlayer of its own (Debtor, Clocker).
@export var library: AnimationLibrary = preload("res://assets/models/ual_library.res")
## Second clip set (UAL2 retargeted); its clip names start with U2_.
@export var library2: AnimationLibrary = preload("res://assets/models/ual2_library.res")
## Boss, gauntlet and memory clips made for this game (order book 6.4); names start with B3_.
@export var library3: AnimationLibrary = preload("res://assets/models/b3_library.res")
## Reworked clips: every "P5_x" in this file replaces clip "x" (player only; set in player.tscn).
@export var override_clips: PackedScene
## Optional weapon glued to a hand bone (the Chrono Blade for the player).
@export var weapon: PackedScene
@export var weapon_bone: String = "DEF-hand.R"
@export var weapon_pos: Vector3 = Vector3(-0.0088, 0.0611, 0.0004)
@export var weapon_rot_deg: Vector3 = Vector3(90, 0, 0)
## Add the CoatFollow modifier if the skeleton has coat bones (Debtor).
@export var coat_follow: bool = true
## Quaternius rigs face +Z; the game's forward is -Z.
@export var yaw_offset: float = PI
## alpha 0 = keep the model's own look
@export var tint: Color = Color(1, 1, 1, 0)
## Rim light so characters read against the dark street (set on the model's materials).
@export var rim: bool = true

var anim: AnimationPlayer
var _meshes: Array[MeshInstance3D] = []
var _base_looks: Dictionary = {} # Per-instance selected finishes, never modify imported material resources.
static var _look_cache: Dictionary = {} # ID -> settings -> weakref; never retain unloaded costumes.
var _overlay: StandardMaterial3D
var _flash_left: float = 0.0
var _flash_color: Color = Color.WHITE
var _glow: Color = Color(0, 0, 0, 0)
var _time: float = 0.0
var _frozen: bool = false
var _speed: float = 1.0
var tempo: float = 1.0:
	set(v):
		tempo = v
		if anim != null and not _frozen:
			anim.speed_scale = v
var trail: SlashTrail
var weapon_node: Node3D
var _fists: Array[BoneAttachment3D] = []
const GUN_SHOWN_S := 0.45
var _gun: Node3D
var _gun_muzzle: Node3D
var _gun_bone: int = -1
var _gun_left: float = 0.0
var _gun_aim: Vector3 = Vector3.FORWARD
var _lean_tw: Tween
var _warned: Dictionary = {}
var skeleton: Skeleton3D
var _glow_mats: Array[StandardMaterial3D] = []  # per-instance copies of `telegraph_glow`
var _glow_base: Array[Color] = []
var _glow_base_e: Array[float] = []
var _tele: float = 0.0
var _steps: Footsteps            # set by walks_like()

func _ready() -> void:
	var inst := model.instantiate() as Node3D
	inst.rotation.y = yaw_offset
	add_child(inst)
	anim = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim == null and library != null:
		anim = AnimationPlayer.new()
		inst.add_child(anim)
		anim.add_animation_library(&"", library)
		if library2 != null:
			anim.add_animation_library(&"u2", library2)
		if library3 != null:
			anim.add_animation_library(&"b3", library3)
	if anim != null and override_clips != null:
		_add_override_clips()
	skeleton = inst.find_child("Skeleton3D", true, false) as Skeleton3D
	preload("res://player/visual/cast_finish.gd").attach(inst)
	_collect(inst)
	if rim:
		_setup_rim()
	_setup_glow_materials()
	if skeleton != null and weapon != null:
		var ba := BoneAttachment3D.new()
		skeleton.add_child(ba)
		ba.bone_name = weapon_bone
		var w := weapon.instantiate() as Node3D
		w.position = weapon_pos
		w.rotation_degrees = weapon_rot_deg
		ba.add_child(w)
		weapon_node = w
		_collect(w)
		_setup_glow_materials()
		trail = SlashTrail.new()
		trail.anchor = w
		add_child(trail)
	if skeleton != null and coat_follow and skeleton.find_bone("coat.F.L") >= 0:
		skeleton.add_child(CoatFollow.new())
		if skeleton.find_bone("coat.F.L_1") >= 0:
			skeleton.add_child(CoatSprings.new())
	_overlay = StandardMaterial3D.new()
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if tint.a > 0.0:
		var t := StandardMaterial3D.new()
		t.albedo_color = Color(tint.r, tint.g, tint.b, 1.0)
		for m in _meshes:
			m.material_override = t

## From now on his steps can be heard: "ground" = shoes on whatever the floor is made of, or a sound of his own.
func walks_like(kind: String, db: float = 0.0) -> void:
	_steps = Footsteps.new(skeleton, self, kind, db)

## Stand-in outfit (GearKit) on top of the model; its glow parts join the attack telegraph.
func wear(id: String) -> void:
	for mi in GearKit.dress(skeleton, id):
		_meshes.append(mi)
	_setup_glow_materials()

func _collect(n: Node) -> void:
	if n is MeshInstance3D:
		_meshes.append(n)
	for c in n.get_children():
		_collect(c)

## Read-only shared variants: selecting the gameplay rim must not mutate another
## instance of the same GLB (notably a rimless cinematic or the shop portrait).
func _readable_look(m: MeshInstance3D, i: int, source: StandardMaterial3D, amount: float, highlight: float, strength: float) -> void:
	var id := source.get_instance_id()
	if not _look_cache.has(id):
		if _look_cache.size() >= 64:
			for old in _look_cache.keys():
				if not is_instance_id_valid(old):
					_look_cache.erase(old)
		_look_cache[id] = {}
	var options: Dictionary = _look_cache[id]
	var key := Vector3(amount, highlight, strength)
	var result: StandardMaterial3D
	if options.has(key):
		result = (options[key] as WeakRef).get_ref() as StandardMaterial3D
	if result == null:
		result = source.duplicate() as StandardMaterial3D
		result.resource_name = source.resource_name
		result.rim_enabled = true
		result.rim = amount
		result.rim_tint = highlight
		if result.emission_enabled and result.resource_name.contains("neon"):
			result.emission_energy_multiplier = source.emission_energy_multiplier * strength
		options[key] = weakref(result)
	if not _base_looks.has(m):
		_base_looks[m] = {}
	_base_looks[m][i] = result
	m.set_surface_override_material(i, result)

func _setup_rim() -> void:
	for m in _meshes:
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i) as StandardMaterial3D
			if mat != null and mat.resource_name != "telegraph_glow":
				_readable_look(m, i, mat, 0.35, 0.5, 1.0)

func boost_readability(rim_amount: float = 0.2, neon_mult: float = 1.2) -> void:
	for m in _meshes:
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i) as StandardMaterial3D
			if mat != null and mat.resource_name != "telegraph_glow":
				_readable_look(m, i, mat, rim_amount, 0.9, neon_mult)

## Colour variant: per-instance copies of the materials, multiplied by `c` (texture kept).
func apply_tint(c: Color) -> void:
	for m in _meshes:
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i) as StandardMaterial3D
			if mat == null or mat.resource_name == "telegraph_glow" or mat.resource_name.ends_with("_skin"):
				continue
			var d := mat.duplicate() as StandardMaterial3D
			d.albedo_color = mat.albedo_color * c
			if d.emission_enabled:
				d.emission = c
			m.set_surface_override_material(i, d)

## Coat colour on the body material of this figure only (white = as painted).
func coat_colour(c: Color) -> void:
	for m in _meshes:
		if m.mesh == null or m.get_parent() is BoneAttachment3D:
			continue
		for i in m.mesh.get_surface_count():
			var original := m.mesh.surface_get_material(i) as StandardMaterial3D
			var base: StandardMaterial3D = (_base_looks.get(m, {}) as Dictionary).get(i, original) as StandardMaterial3D
			if base == null or base.resource_name == "telegraph_glow" or base.resource_name.ends_with("_skin"):
				continue
			if c == Color.WHITE:
				m.set_surface_override_material(i, base if base != original else null)
				continue
			var d := base.duplicate() as StandardMaterial3D
			d.albedo_color = base.albedo_color * c
			m.set_surface_override_material(i, d)

## The Gift ending: he is the light in somebody else's wrist now.
func as_hologram() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/hologram.gdshader")
	mat.set_shader_parameter("holo_color", Color(0.10, 0.85, 1.0))
	mat.set_shader_parameter("flicker", 0.2)
	mat.set_shader_parameter("glitch", 0.02)
	for m in _meshes:
		m.material_override = mat

var glow_color: Color = Color(1.0, 0.08, 0.04)

## Give every mesh its own copy of the `telegraph_glow` material (glb materials are shared by all instances).
func _setup_glow_materials() -> void:
	for m in _meshes:
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i) as StandardMaterial3D
			if mat != null and mat.resource_name == "telegraph_glow" and m.get_surface_override_material(i) == null:
				var c := mat.duplicate() as StandardMaterial3D
				m.set_surface_override_material(i, c)
				_glow_mats.append(c)
				_glow_base.append(c.emission)
				_glow_base_e.append(c.emission_energy_multiplier)

## Telegraph ramp 0..1: emission x1 -> x6 and tint toward bright red. 0 = normal look.
func set_telegraph(k: float, max_mult: float = 6.0) -> void:
	_tele = clampf(k, 0.0, 1.0)
	for i in _glow_mats.size():
		var c := _glow_mats[i]
		c.emission = _glow_base[i].lerp(glow_color, _tele)
		c.emission_energy_multiplier = lerpf(_glow_base_e[i], _glow_base_e[i] * max_mult, _tele)

func _add_override_clips() -> void:
	var src := override_clips.instantiate()
	var from := src.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var lib := AnimationLibrary.new()
	for n in from.get_animation_list():
		if String(n).begins_with("P5_"):
			lib.add_animation(n, from.get_animation(n))
	anim.add_animation_library(&"p5", lib)
	src.free()

## A reworked clip wins; "U2_x" lives in the second library.
func _key(clip: StringName) -> StringName:
	var better := StringName("p5/P5_" + clip)
	if anim != null and anim.has_animation(better):
		return better
	if String(clip).begins_with("B3_"):
		return StringName("b3/" + clip)
	return StringName("u2/" + clip) if String(clip).begins_with("U2_") else clip

func has_clip(clip: StringName) -> bool:
	return anim != null and anim.has_animation(_key(clip))

func clip_length(clip: StringName) -> float:
	return anim.get_animation(_key(clip)).length if has_clip(clip) else 1.0

## One attack: the blow at `hit_s` in the clip shows exactly `startup` seconds from now.
func play_move(clip: StringName, hit_s: float, startup: float, speed: float, rec: StringName = &"") -> void:
	if not has_clip(clip):
		play(clip)
		return
	var from := hit_s - startup * speed
	if from < 0.0:
		from = 0.0
		speed = hit_s / maxf(startup, 0.01)
	play(clip, speed, minf(0.09, startup * 0.65))
	anim.seek(from, false)
	if rec != &"" and has_clip(rec):
		anim.queue(_key(rec))

## Debt Gauntlets on both arms instead of the blade.
func show_fists(on: bool) -> void:
	if skeleton == null:
		return
	if on and _fists.is_empty():
		_fists = HandGear.fists(self, skeleton)
		for f in _fists:
			_collect(f)
		_setup_glow_materials()
	for f in _fists:
		f.visible = on
	if weapon_node != null:
		weapon_node.visible = not on
	if trail != null:
		trail.visible = not on

## The Tick pistol comes out for a moment, points along `aim` and goes away again. Returns the end of its barrel.
func show_gun(aim: Vector3) -> Vector3:
	if _gun == null:
		_gun = HandGear.tick()
		add_child(_gun)
		_gun_bone = skeleton.find_bone("DEF-hand.L")
		_gun_muzzle = _gun.find_child("muzzle", true, false) as Node3D
	_gun_left = GUN_SHOWN_S
	_gun_aim = aim
	_gun.visible = true
	_place_gun()
	return _gun_muzzle.global_position if is_instance_valid(_gun_muzzle) else _gun.global_position

func _place_gun() -> void:
	var hand := (skeleton.global_transform * skeleton.get_bone_global_pose(_gun_bone)).origin
	var up := Vector3.UP if absf(_gun_aim.y) < 0.95 else Vector3.BACK
	_gun.global_transform = Transform3D(Basis.looking_at(-_gun_aim, up), hand + _gun_aim * 0.06)   # the barrel is the model's +Z

## Play once, then drop back into a looping clip.
func play_then(clip: StringName, speed: float, next: StringName) -> void:
	play(clip, speed)
	if has_clip(next):
		anim.queue(_key(next))

## Freeze on one pose of a clip (juggled enemies).
func hold_pose(clip: StringName, at_s: float) -> void:
	play(clip, 0.001)
	if has_clip(clip):
		anim.seek(at_s, true)

## Small knock-back lean, springs back.
func lean(amount: float = 0.28) -> void:
	if _lean_tw != null and _lean_tw.is_valid():
		_lean_tw.kill()
	rotation.x = amount
	_lean_tw = create_tween()
	_lean_tw.tween_property(self, "rotation:x", 0.0, 0.22).set_ease(Tween.EASE_OUT)

func play(clip: StringName, speed: float = 1.0, blend: float = 0.08) -> void:
	if anim == null:
		return
	var n := _key(clip)
	if not has_clip(clip):
		if not _warned.has(clip):
			_warned[clip] = true
			push_warning("PlayerVisual: clip '%s' missing, using Idle" % clip)
		n = _key(&"Idle")
	var looping := anim.get_animation(n).loop_mode != Animation.LOOP_NONE
	if looping and anim.current_animation == n and anim.is_playing() and is_equal_approx(speed, _speed):
		anim.speed_scale = 0.0 if _frozen else 1.0
		return
	_speed = speed
	anim.clear_queue()
	# Stopping EVERY previous clip discards its pose and nullifies the requested crossfade.
	# Keep the outgoing clip playing for the blend; only restart the same one-shot.
	if anim.current_animation == n:
		anim.stop(true)
	anim.play(n, blend, speed, speed < 0.0)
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
	if _steps != null:
		_steps.tick(delta)
	if _gun_left > 0.0:
		_gun_left -= delta
		_place_gun()
		if _gun_left <= 0.0:
			_gun.visible = false
	_flash_left = maxf(_flash_left - delta, 0.0)
	var c := Color(0, 0, 0, 0)
	if _flash_left > 0.0:
		c = Color(_flash_color.r, _flash_color.g, _flash_color.b, 0.85 * _flash_color.a)
	elif _glow.a > 0.0:
		c = Color(_glow.r, _glow.g, _glow.b, _glow.a * (0.65 + 0.35 * sin(_time * 24.0)))
	_overlay.albedo_color = c
	var mat: Material = _overlay if c.a > 0.01 else null
	for m in _meshes:
		m.material_overlay = mat
