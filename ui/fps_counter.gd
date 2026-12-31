extends Label
## Debug builds with the counter showing also print one `BS3D_PERF` line every 5 s (read by tools/phone_perf.sh) and one
## `BS3D_SCENE` line on each change of place. Release builds print nothing. Off in a debug build too with `-- --no-diag`
## or the export feature `no_diag`. Fields: docs/DIAGNOSTICS.md.
const PERF_EVERY_S := 5.0

## Engine errors since the counter first appeared. Counts only: the engine still prints every one.
class ErrorCount extends Logger:
	var count := 0
	var _lock := Mutex.new()   # errors can come from any thread
	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == Logger.ERROR_TYPE_WARNING:
			return
		_lock.lock()
		count += 1
		_lock.unlock()

static var errors: ErrorCount
static var _last_place := ""
var _frames := PackedFloat32Array()
var _t := 0.0
var _n := 0
var _worst := 0.0
var _draws := 0
var _place := ""
## Small FPS readout, bottom-right. Shown in Android debug builds (and with `-- --fps` on any build) so a phone test can read the speed.
static func wanted() -> bool:
	return (OS.has_feature("android") and OS.is_debug_build()) or OS.get_cmdline_user_args().has("--fps")

static func logging() -> bool:
	return OS.is_debug_build() and not OS.has_feature("no_diag") and not OS.get_cmdline_user_args().has("--no-diag")

static func attach(parent: Node) -> void:
	if not wanted():
		return
	if logging() and errors == null:
		errors = ErrorCount.new()
		OS.add_logger(errors)
	var l := (load("res://ui/fps_counter.gd") as GDScript).new() as Label
	l.name = "FpsCounter"
	parent.add_child(l)

func _ready() -> void:
	add_theme_font_size_override("font_size", 16)
	add_theme_color_override("font_color", Color(0.4, 1.0, 0.5))
	add_theme_constant_override("outline_size", 5)
	add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_left = -300.0
	offset_top = -34.0
	offset_right = -12.0
	offset_bottom = -8.0
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(d: float) -> void:
	if logging():
		_log_perf(d)
	text = "%d FPS  %.1f ms  %d draws" % [Engine.get_frames_per_second(), 1000.0 / maxf(Engine.get_frames_per_second(), 1.0),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]

## A window belongs to one place: walking somewhere else starts a new one.
func _log_perf(d: float) -> void:
	var at := place()
	if at != _place:
		if at != _last_place:
			print("BS3D_SCENE from=%s to=%s t=%.1f errors=%d" % [_last_place if _last_place != "" else "-", at, Time.get_ticks_msec() / 1000.0, _errors()])
			_last_place = at
		_frames.clear()
		_place = at
		_t = 0.0
		_n = 0
		_worst = 0.0
		_draws = 0
		return
	_t += d
	_n += 1
	_worst = maxf(_worst, d)
	_frames.append(d)
	_draws = maxi(_draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	if _t < PERF_EVERY_S:
		return
	var enemies := 0
	for e in get_tree().get_nodes_in_group("clockers"):
		if (e as Clocker).is_alive():
			enemies += 1
	_frames.sort()
	print("BS3D_PERF place=%s avg=%.1f low=%.1f draws=%d enemies=%d p50_ms=%.1f p95_ms=%.1f p99_ms=%.1f tex_mb=%.0f vid_mb=%.0f static_mb=%.0f errors=%d" % [
		_place, _n / _t, 1.0 / maxf(_worst, 0.0001), _draws, enemies,
		percentile(_frames, 50) * 1000.0, percentile(_frames, 95) * 1000.0, percentile(_frames, 99) * 1000.0,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, _errors()])
	_frames.clear()
	_t = 0.0
	_n = 0
	_worst = 0.0
	_draws = 0

## "hub", "arena_NN" while its fight runs, "street" between fights, else the scene's name.
func place() -> String:
	var mc := get_tree().get_first_node_in_group("mission") as MissionController
	if mc != null:
		return "arena_%02d" % (mc.current_arena + 1) if mc.state == &"arena" else "street"
	var scene := get_tree().current_scene
	return String(scene.name).to_lower().replace(" ", "_") if scene != null else "unknown"

static func _errors() -> int:
	return errors.count if errors != null else 0

## Nearest-rank percentile of an ascending list; 0 when empty.
static func percentile(sorted: PackedFloat32Array, pct: int) -> float:
	if sorted.is_empty():
		return 0.0
	return sorted[clampi(ceili(pct / 100.0 * sorted.size()) - 1, 0, sorted.size() - 1)]
