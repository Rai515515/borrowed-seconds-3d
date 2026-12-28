class_name GraphicsQuality
extends Node
## Device-local rendering preference, deliberately independent of save/story and combat balance.
## One lightweight controller on the tree (like Music); no autoload or renderer swap.
const SETTINGS_PATH := "user://graphics.cfg"
const BALANCED := 0
const PERFORMANCE := 1
const QUALITY := 2
const LABELS := ["Balanced", "Performance", "Quality"]
const BALANCED_WEB_SCALE := 0.80
const PERFORMANCE_SCALE := 0.65
const MIN_AUTO_SCALE := 0.62
const SAMPLE_SECONDS := 2.0
const CHANGE_COOLDOWN := 10.0

static var _instance: GraphicsQuality
static var _mode: int = BALANCED
var _seconds: float = 0.0
var _frames: int = 0
var _slow_windows: int = 0
var _fast_windows: int = 0
var _cooldown: float = 0.0
var _scale: float = 1.0

static func install(context: Node) -> void:
	if is_instance_valid(_instance):
		return
	_instance = GraphicsQuality.new()
	_instance.name = "GraphicsQuality"
	_instance.process_mode = Node.PROCESS_MODE_ALWAYS
	# During Save's initial _ready, the root is still adding its autoloads.
	context.get_tree().root.add_child.call_deferred(_instance)

static func label() -> String:
	return LABELS[_mode]

static func cycle() -> void:
	set_mode((_mode + 1) % LABELS.size())

static func set_mode(mode: int) -> void:
	_mode = clampi(mode, BALANCED, QUALITY)
	if is_instance_valid(_instance) and _instance.is_inside_tree():
		_instance._apply_mode(true)

static func is_browser() -> bool:
	return OS.has_feature("web")

static func reflection_probes_enabled() -> bool:
	# Compatibility's probe updates are costly on the browser; the night sky
	# still supplies reflection/ambient lighting, with authored emissive materials.
	return not is_browser()

static func initial_scale(mode: int, web: bool) -> float:
	if mode == PERFORMANCE:
		return PERFORMANCE_SCALE
	if mode == QUALITY or not web:
		return 1.0
	return BALANCED_WEB_SCALE

## Pure rendering-only heuristic, tested independently of a real GPU.
## A single slow frame or menu pause should never trigger a resolution resize.
static func auto_step(scale: float, slow_windows: int, fast_windows: int) -> float:
	if slow_windows >= 2:
		return maxf(MIN_AUTO_SCALE, scale - 0.06)
	if fast_windows >= 6:
		return minf(BALANCED_WEB_SCALE, scale + 0.06)
	return scale

func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		var config := ConfigFile.new()
		if config.load(SETTINGS_PATH) == OK:
			_mode = clampi(int(config.get_value("graphics", "mode", BALANCED)), BALANCED, QUALITY)
	_apply_mode(false)
	set_process(is_browser() and DisplayServer.get_name() != "headless")

func _apply_mode(persist: bool) -> void:
	_scale = initial_scale(_mode, is_browser())
	_slow_windows = 0
	_fast_windows = 0
	_seconds = 0.0
	_frames = 0
	_cooldown = CHANGE_COOLDOWN
	if DisplayServer.get_name() != "headless":
		_apply_scale()
		if persist:
			var config := ConfigFile.new()
			config.set_value("graphics", "mode", _mode)
			config.save(SETTINGS_PATH)
	_update_particle_budget()
	var scene := get_tree().current_scene
	if scene != null:
		configure_world(scene)

func _apply_scale() -> void:
	# 3D-only resolution scaling: dialogue, HUD and touch geometry stay native.
	var root_view := get_tree().root
	root_view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	root_view.scaling_3d_scale = _scale
	root_view.msaa_3d = Viewport.MSAA_DISABLED if is_browser() or _mode == PERFORMANCE else Viewport.MSAA_4X

static func _update_particle_budget() -> void:
	# Purely decorative sparks; don't change actual projectiles/enemies/wave caps.
	if _mode == PERFORMANCE:
		HitSpark.max_alive = 90
		HitSpark.amount_scale = 0.50
	elif is_browser() and _mode == BALANCED:
		HitSpark.max_alive = 140
		HitSpark.amount_scale = 0.75
	else:
		HitSpark.max_alive = 200
		HitSpark.amount_scale = 1.0

## Apply only to regular story/game world roots; MemoryPlayer has its own lighting.
## Safe to repeat when the menu changes graphics mode.
static func configure_world(root: Node) -> void:
	for node in root.find_children("*", "Light3D", true, false):
		var light := node as Light3D
		if root.is_inside_tree() and light.get_viewport() != root.get_viewport():
			continue # film has a separate SubViewport and independently authored lighting
		if light is OmniLight3D or light is SpotLight3D:
			# Comfort cap for environmental fills, not a change to damaging attacks.
			light.light_energy = minf(light.light_energy, 1.35)
			if is_browser():
				light.shadow_enabled = false
				light.distance_fade_enabled = true
				light.distance_fade_begin = 22.0
				light.distance_fade_length = 6.0
				if light is OmniLight3D:
					(light as OmniLight3D).omni_range = minf((light as OmniLight3D).omni_range, 8.0)
	if is_browser():
		for node in root.find_children("*", "ReflectionProbe", true, false):
			(node as ReflectionProbe).visible = false
	for name in ["Rain0", "Rain1"]:
		for node in root.find_children(name, "MeshInstance3D", true, false):
			# One additive rain sheet is enough for the setting on Balanced web.
			var rain := node as MeshInstance3D
			rain.visible = _mode != PERFORMANCE and (name != "Rain1" or not is_browser() or _mode == QUALITY)
			if rain.material_override is ShaderMaterial:
				(rain.material_override as ShaderMaterial).set_shader_parameter("strength", 0.13)
	var world := root.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world != null and world.environment != null:
		# The night environment is shared across scenes. Keep per-scene mode changes local.
		if not world.has_meta("graphics_local_env"):
			world.set_meta("graphics_local_env", true)
			var original := world.environment
			world.set_meta("graphics_original_glow", original.glow_enabled)
			world.environment = original.duplicate() as Environment
		world.environment.glow_enabled = bool(world.get_meta("graphics_original_glow")) and _mode != PERFORMANCE

func _process(delta: float) -> void:
	if _mode != BALANCED or get_tree().current_scene == null or get_tree().paused or not get_window().has_focus() or delta > 0.5:
		_seconds = 0.0
		_frames = 0
		_slow_windows = 0
		_fast_windows = 0
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	_seconds += delta
	_frames += 1
	if _seconds < SAMPLE_SECONDS:
		return
	var avg_fps := float(_frames) / _seconds
	_seconds = 0.0
	_frames = 0
	_slow_windows = _slow_windows + 1 if avg_fps < 40.0 else 0
	_fast_windows = _fast_windows + 1 if avg_fps >= 57.0 else 0
	if _cooldown > 0.0:
		return
	var next := auto_step(_scale, _slow_windows, _fast_windows)
	if not is_equal_approx(next, _scale):
		_scale = next
		_slow_windows = 0
		_fast_windows = 0
		_cooldown = CHANGE_COOLDOWN
		_apply_scale()
