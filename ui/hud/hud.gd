class_name Hud
extends CanvasLayer
## Draft HUD (plain Control nodes, built in code): player health bar top-left, style rank + progress right,
## thin bar over the lock-on target, banner text, wave counter, mission-clear panel.
const RANK_COLORS: Array[Color] = [
	Color(0.65, 0.7, 0.8), Color(0.45, 0.85, 1.0), Color(0.3, 1.0, 0.75), Color(1.0, 0.85, 0.3),
	Color(1.0, 0.55, 0.2), Color(1.0, 0.3, 0.45), Color(1.0, 0.25, 0.9)]
var player: Player
var hp_bar: ProgressBar
var hp_label: Label
var rank_label: Label
var rank_bar: ProgressBar
var pts_label: Label
var lock_bar: ProgressBar
var banner: Label
var wave_label: Label
var help_label: Label
var clear_panel: PanelContainer
var clear_text: Label
var _banner_left: float = 0.0
var _last_rank: int = 0

func _ready() -> void:
	layer = 10
	# --- health (top-left) ---
	var hp_box := VBoxContainer.new()
	hp_box.position = Vector2(20, 16)
	add_child(hp_box)
	hp_label = _label("HP", 18)
	hp_box.add_child(hp_label)
	hp_bar = _bar(Vector2(320, 22), Color(0.25, 0.95, 0.5))
	hp_box.add_child(hp_bar)
	wave_label = _label("", 18)
	hp_box.add_child(wave_label)
	# --- style (right) ---
	var st := Control.new()
	st.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	st.position = Vector2(-220, 12)
	add_child(st)
	rank_label = _label("D", 110)
	rank_label.position = Vector2(30, 0)
	rank_label.add_theme_constant_override("outline_size", 8)
	rank_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	st.add_child(rank_label)
	rank_bar = _bar(Vector2(180, 10), Color.WHITE)
	rank_bar.position = Vector2(0, 128)
	st.add_child(rank_bar)
	pts_label = _label("", 14)
	pts_label.position = Vector2(0, 150)
	st.add_child(pts_label)
	# --- lock-on bar ---
	lock_bar = _bar(Vector2(96, 6), Color(1.0, 0.35, 0.3))
	for n in ["background", "fill"]:
		var lsb := lock_bar.get_theme_stylebox(n) as StyleBoxFlat
		lsb.set_border_width_all(1 if n == "background" else 0)
		lsb.set_content_margin_all(0)
	lock_bar.visible = false
	add_child(lock_bar)
	# --- banner ---
	banner = _label("", 44)
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.position = Vector2(-300, 110)
	banner.custom_minimum_size = Vector2(600, 0)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_constant_override("outline_size", 8)
	banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	add_child(banner)
	# --- help (bottom) ---
	help_label = _label("WASD move  Space jump  J attack  K Tick (hold)  Shift dodge  Q lock-on / switch (hold: let go)  arrows/mouse camera   |   F2 training   Pad: X atk, Y Tick, A jump, B dodge, RB lock", 14)
	help_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	help_label.position = Vector2(16, -28)
	help_label.modulate = Color(1, 1, 1, 0.55)
	add_child(help_label)
	# --- clear panel ---
	clear_panel = PanelContainer.new()
	clear_panel.set_anchors_preset(Control.PRESET_CENTER)
	clear_panel.position = Vector2(-230, -150)
	clear_panel.custom_minimum_size = Vector2(460, 300)
	clear_panel.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.1, 0.92)
	sb.border_color = Color(0.1, 0.9, 1.0)
	sb.set_border_width_all(3)
	sb.set_content_margin_all(24)
	clear_panel.add_theme_stylebox_override("panel", sb)
	clear_text = _label("", 28)
	clear_panel.add_child(clear_text)
	add_child(clear_panel)
	StyleMeter.rank_changed.connect(_on_rank_changed)

func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(0.9, 0.97, 1.0))
	return l

func _bar(size: Vector2, col: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = size
	b.size = size
	b.show_percentage = false
	b.add_theme_font_size_override("font_size", 1) # keeps the bar as thin as we ask for
	b.min_value = 0.0
	b.max_value = 1.0
	b.value = 1.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.02, 0.03, 0.06, 0.8)
	bg.border_color = Color(0.5, 0.9, 1.0, 0.8)
	bg.set_border_width_all(2)
	b.add_theme_stylebox_override("background", bg)
	var fg := StyleBoxFlat.new()
	fg.bg_color = col
	b.add_theme_stylebox_override("fill", fg)
	return b

func bind_player(p: Player) -> void:
	player = p

func show_banner(text: String, seconds: float = 2.0) -> void:
	banner.text = text
	banner.modulate.a = 1.0
	_banner_left = seconds

func hide_banner_now() -> void:
	_banner_left = 0.0
	banner.text = ""

func set_wave_text(text: String) -> void:
	wave_label.text = text

func show_clear(text: String) -> void:
	clear_text.text = text
	clear_panel.visible = true

func hide_clear() -> void:
	clear_panel.visible = false

func _on_rank_changed(_r: String) -> void:
	var up := StyleMeter.rank_index > _last_rank
	_last_rank = StyleMeter.rank_index
	rank_label.pivot_offset = rank_label.size * 0.5
	if up:
		rank_label.scale = Vector2(1.5, 1.5)
		create_tween().tween_property(rank_label, "scale", Vector2.ONE, 0.25)

func _process(delta: float) -> void:
	if _banner_left > 0.0:
		_banner_left -= delta
		if _banner_left < 0.5:
			banner.modulate.a = maxf(_banner_left / 0.5, 0.0)
	if player != null and is_instance_valid(player):
		var h := player.health
		hp_bar.value = h.current / h.max_health
		hp_label.text = "HP  %d / %d" % [ceili(h.current), int(h.max_health)]
		var fill := hp_bar.get_theme_stylebox("fill") as StyleBoxFlat
		fill.bg_color = Color(0.25, 0.95, 0.5).lerp(Color(1.0, 0.25, 0.2), 1.0 - hp_bar.value)
	var ri := StyleMeter.rank_index
	rank_label.text = StyleMeter.rank()
	rank_label.add_theme_color_override("font_color", RANK_COLORS[ri])
	rank_bar.value = StyleMeter.progress_to_next()
	(rank_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = RANK_COLORS[ri]
	pts_label.text = "%d pts" % int(StyleMeter.points)
	_update_lock_bar()

func _update_lock_bar() -> void:
	var t: Node3D = player.lock_target if player != null and is_instance_valid(player) else null
	var cam := get_viewport().get_camera_3d()
	if t == null or cam == null or not is_instance_valid(t):
		lock_bar.visible = false
		return
	var hc := t.get_node_or_null("Health") as HealthComponent
	var head := t.global_position + Vector3(0, 2.2, 0)
	if hc == null or cam.is_position_behind(head):
		lock_bar.visible = false
		return
	lock_bar.visible = true
	lock_bar.value = hc.current / hc.max_health
	lock_bar.position = cam.unproject_position(head) - Vector2(lock_bar.size.x * 0.5, 0)
