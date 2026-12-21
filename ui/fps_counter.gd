extends Label
## Small FPS readout, bottom-right. Shown in Android debug builds (and with `-- --fps` on any build) so a phone test can read the speed.
static func wanted() -> bool:
	return (OS.has_feature("android") and OS.is_debug_build()) or OS.get_cmdline_user_args().has("--fps")

static func attach(parent: Node) -> void:
	if not wanted():
		return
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

func _process(_d: float) -> void:
	text = "%d FPS  %.1f ms  %d draws" % [Engine.get_frames_per_second(), 1000.0 / maxf(Engine.get_frames_per_second(), 1.0),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]
