class_name Hud
extends CanvasLayer
## Draft HUD (plain Control nodes, built in code): player health bar top-left, style rank + progress right,
## thin bar over the lock-on target, banner text, wave counter, mission-clear panel.
const RANK_COLORS: Array[Color] = [
	Color(0.74, 0.70, 0.68), Color(0.45, 0.80, 1.0), Color(0.40, 0.97, 0.80), Color(1.0, 0.82, 0.34),
	Color(1.0, 0.55, 0.22), Color(1.0, 0.32, 0.45), Color(1.0, 0.45, 0.95)]
var player: Player
var hp_bar: ProgressBar
var hp_label: Label
var rank_label: Label
var rank_dial: RankDial
var dial: WristDial
var pts_label: Label
var lock_bar: ProgressBar
var banner: Label
var wave_label: Label
var help_label: Label
var clear_panel: PanelContainer
var clear_box: VBoxContainer
var clear_text: Label
var clear_button: Button
var slip: Receipt
var _banner_left: float = 0.0
var _banner_queue: Array = []   # waiting banners [text, seconds], max 2
var _modals: Array = []         # open pause / shop screens
var _last_rank: int = 0
# --- story ---
var objective: Label
var sub_panel: PanelContainer
var sub_name: Label
var sub_text: Label
var _sub_on_top: bool = false   # phones: subtitles share the banner's spot
var _lines: Array = []      # queued [speaker, text]
var _line_t: float = 0.0
var timer_bar: ProgressBar
var timer_label: Label
var boss_box: VBoxContainer
var boss_bar: ProgressBar
var stagger_bar: ProgressBar
var boss: Node3D
var boss_name: Label          # text set by the mission's story director
const CHARS_PER_S := 40.0
const BANNER_Y := 108.0       # above the touch Borrow / Heal row
var _top_stack: VBoxContainer # hold timer + boss bars, top centre
var _boss_hold: float = 0.0   # the boss bar waits this long, so the title card has the spot to itself
var sec_label: Label
var debt_tint: ColorRect
var buffs: Control
var perf_label: Label   # F3
var _t: float = 0.0

func _ready() -> void:
	layer = 10
	add_to_group("hud")
	# --- the Dial and health (top-left) ---
	var plate := Panel.new()          # keeps names and numbers readable over bright signs
	var pb := TicketBox.make(TicketBox.Kind.SLANT, Color(Ui.INK, 0.66))
	plate.add_theme_stylebox_override("panel", pb)
	plate.position = Vector2(64, 10)
	plate.size = Vector2(312, 100)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.set_meta("hud_underlay", true)
	add_child(plate)
	dial = WristDial.new()
	dial.position = Vector2(16, 12)
	dial.custom_minimum_size = Vector2(98, 98)
	dial.size = Vector2(98, 98)
	add_child(dial)
	var hp_box := VBoxContainer.new()
	hp_box.position = Vector2(126, 14)
	hp_box.add_theme_constant_override("separation", 3)
	add_child(hp_box)
	hp_label = _label("HP", 18, true)
	hp_box.add_child(hp_label)
	hp_bar = _bar(Vector2(236, 20), Ui.LIFE)
	hp_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	hp_box.add_child(hp_bar)
	sec_label = _label("", 15)
	hp_box.add_child(sec_label)
	buffs = Control.new()
	buffs.custom_minimum_size = Vector2(236, 28)
	buffs.draw.connect(_draw_buffs)
	hp_box.add_child(buffs)
	var todo := VBoxContainer.new()          # what to do now, under the Dial
	todo.position = Vector2(20, 118)
	todo.add_theme_constant_override("separation", 0)
	add_child(todo)
	wave_label = _label("", 16)
	todo.add_child(wave_label)
	debt_tint = ColorRect.new()
	debt_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	debt_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	debt_tint.color = Color(0.6, 0.1, 0.9, 0.0)
	debt_tint.set_meta("hud_underlay", true)
	add_child(debt_tint)
	perf_label = _label("", 14)
	perf_label.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	perf_label.position.x = 16
	perf_label.visible = false
	add_child(perf_label)
	(load("res://ui/fps_counter.gd") as GDScript).attach(self)
	# --- style (right): rank letter, bar, points, stacked so they never touch ---
	var st := VBoxContainer.new()
	st.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	st.position = Vector2(-200, 12)
	st.custom_minimum_size = Vector2(180, 0)
	add_child(st)
	rank_dial = RankDial.new()
	rank_dial.custom_minimum_size = Vector2(180, 138)
	st.add_child(rank_dial)
	rank_label = _label("D", 76, true)
	rank_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rank_dial.add_child(rank_label)
	pts_label = _label("", 15)
	pts_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st.add_child(pts_label)
	# --- lock-on bar ---
	lock_bar = _bar(Vector2(96, 6), Ui.DEBT)
	lock_bar.visible = false
	add_child(lock_bar)
	# --- banner ---
	banner = _label("", 46, true)
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.position = Vector2(-270, BANNER_Y)
	banner.custom_minimum_size = Vector2(540, 0)
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # long banners wrap instead of growing sideways
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_constant_override("outline_size", 8)
	banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	banner.visible = false
	add_child(banner)
	# --- help (bottom) ---
	help_label = _label("WASD move  Space jump  J attack  K Tick (hold)  Shift dodge  Q lock / switch  E overclock  F heal  Esc pause  arrows/mouse camera   |   F2 training", 14)
	help_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	help_label.position = Vector2(16, -28)
	help_label.modulate = Color(1, 1, 1, 0.55)
	help_label.visible = not DisplayServer.is_touchscreen_available()   # keyboard hints mean nothing on a phone
	add_child(help_label)
	# --- clear panel ---
	clear_panel = PanelContainer.new()
	# centred and grows both ways from the middle, so the text + button always fit on a short phone screen
	clear_panel.set_anchors_preset(Control.PRESET_CENTER)
	clear_panel.offset_left = 0.0
	clear_panel.offset_right = 0.0
	clear_panel.offset_top = 0.0
	clear_panel.offset_bottom = 0.0
	clear_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	clear_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	clear_panel.custom_minimum_size = Vector2(460, 0)
	clear_panel.visible = false
	clear_panel.add_theme_stylebox_override("panel", Ui.receipt())
	clear_box = VBoxContainer.new()
	clear_panel.add_child(clear_box)
	clear_box.add_theme_constant_override("separation", 10)
	clear_text = _label("", 22)
	clear_text.visible = false          # kept as plain text; the receipt shows it
	clear_box.add_child(clear_text)
	add_child(clear_panel)
	StyleMeter.rank_changed.connect(_on_rank_changed)
	_build_story()

func _build_story() -> void:
	objective = _label("", 20)
	objective.add_theme_color_override("font_color", Ui.BRASS)
	Ui.plate(objective, Ui.BRASS)
	objective.visible = false
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective.custom_minimum_size.x = 316
	var stack := wave_label.get_parent()   # under the Dial: objective, then wave
	stack.add_child(objective)
	stack.move_child(objective, wave_label.get_index())
	sub_panel = PanelContainer.new()
	sub_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	sub_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sub_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sub_panel.offset_left = -360
	sub_panel.offset_right = 360
	sub_panel.offset_top = -120
	sub_panel.offset_bottom = -48
	sub_panel.visible = false
	sub_panel.add_theme_stylebox_override("panel", Ui.slip())
	var v := VBoxContainer.new()
	sub_panel.add_child(v)
	v.add_theme_constant_override("separation", 1)
	sub_name = _label("", 16, true)
	v.add_child(sub_name)
	sub_text = _label("", 20)
	sub_text.custom_minimum_size = Vector2(690, 0)
	sub_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sub_text)
	add_child(sub_panel)
	StoryData.place_subtitle(sub_panel, sub_text)
	_sub_on_top = sub_panel.anchor_top == 0.0
	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.position = Vector2(-260, 14)
	top.custom_minimum_size = Vector2(520, 0)
	add_child(top)
	_top_stack = top
	timer_label = _label("", 22, true)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(timer_label)
	timer_bar = _bar(Vector2(520, 10), Ui.TIME)
	timer_bar.visible = false
	top.add_child(timer_bar)
	boss_box = VBoxContainer.new()
	boss_box.visible = false
	top.add_child(boss_box)
	boss_name = _label("", 24, true)
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name.add_theme_constant_override("outline_size", 6)
	boss_name.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	boss_box.add_child(boss_name)
	boss_bar = _bar(Vector2(520, 18), Ui.DEBT)
	boss_box.add_child(boss_bar)
	stagger_bar = _bar(Vector2(520, 7), Ui.BRASS)
	boss_box.add_child(stagger_bar)

func set_objective(text: String) -> void:
	text = StoryData.with_keys(text)
	if objective.text == text:
		return
	objective.text = text
	objective.visible = text != ""
	objective.modulate = Color(3, 3, 3, 1)
	create_tween().tween_property(objective, "modulate", Color.WHITE, 0.9)

## Queue subtitle lines ([speaker, text]); they type out and advance by themselves. Never pauses the game.
func say(lines: Array) -> void:
	_lines.append_array(lines)
	while _lines.size() > 5:   # never let old talk pile up behind the action
		_lines.remove_at(1)

## seconds_left < 0 hides the bar
func set_timer(seconds_left: float, total: float = 1.0) -> void:
	timer_bar.visible = seconds_left >= 0.0
	timer_label.text = "HOLD  %d" % ceili(seconds_left) if seconds_left >= 0.0 else ""
	timer_bar.value = clampf(seconds_left / total, 0.0, 1.0)

func set_boss(b: Node3D) -> void:
	boss = b
	_boss_hold = 0.0
	boss_box.visible = b != null

## Boss entrance: the name as a big title first, then the bar (sooner if the boss is hit). Call after set_boss.
func boss_title(text: String, seconds: float) -> void:
	hide_banner_now()
	show_banner(text, seconds)
	_boss_hold = seconds
	boss_box.visible = false

## The banner always sits below whatever the top-centre stack is showing.
func _place_banner() -> void:
	banner.position.y = maxf(BANNER_Y, _top_stack.position.y + _top_stack.get_combined_minimum_size().y + 8.0)

func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_F3:
		perf_label.visible = not perf_label.visible

func _update_perf() -> void:
	if not perf_label.visible:
		return
	var fps := Engine.get_frames_per_second()
	var alive := 0
	for c in get_tree().get_nodes_in_group("clockers"):
		if (c as Clocker).is_alive():
			alive += 1
	perf_label.text = "FPS %d\nframe %.1f ms\ndraw calls %d\nenemies %d" % [fps, 1000.0 / maxf(fps, 1.0),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), alive]

## Main button under the rank screen text, e.g. "Return to the Night Market".
func add_clear_button(text: String, cb: Callable) -> void:
	if clear_button != null and is_instance_valid(clear_button):
		clear_button.queue_free()
	clear_button = Button.new()
	clear_button.text = text
	clear_button.custom_minimum_size = Vector2(340, 44)
	Ui.style(clear_button, 20, Ui.PAPER, true)
	Ui.on_paper(clear_button)
	clear_button.pressed.connect(cb)
	clear_box.add_child(clear_button)
	clear_button.grab_focus()
	(load("res://ui/touch/touch_controls.gd") as GDScript).fit(self)
	_centre_clear.call_deferred()

## Active power-ups: a ring that runs down, with the name under the HP bar.
func _draw_buffs() -> void:
	if Loot.current == null or not is_instance_valid(Loot.current):
		return
	var x := 16.0
	for k in Loot.current.active:
		var info: Dictionary = Pickup.KINDS[k]
		var left := clampf(float(Loot.current.active[k]) / float(info["time"]), 0.0, 1.0)
		buffs.draw_circle(Vector2(x, 16), 7.0, info["color"])
		buffs.draw_arc(Vector2(x, 16), 13.0, -PI / 2, -PI / 2 + TAU * left, 24, info["color"], 3.0)
		buffs.draw_string(Ui.TEXT, Vector2(x + 18, 21), info["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		x += 116.0

func _update_time(delta: float) -> void:
	_t += delta
	var debt := TimeDebt.debt
	var owing := debt > 0.05
	var txt := "YOU OWE  %.1f / %d" % [debt, int(TimeDebt.credit_line)] if owing else "SECONDS"
	if TimeDebt.overclock:
		txt += "   BORROWING"
	if sec_label.text != txt:
		sec_label.text = txt
		sec_label.add_theme_color_override("font_color", Ui.DEBT if owing else (Ui.BRASS if TimeDebt.overclock else Ui.TIME))
	dial.queue_redraw()
	debt_tint.color.a = 0.07 + 0.05 * sin(_t * 9.0) if debt >= 5.0 else 0.0
	debt_tint.visible = debt >= 5.0   # a full-screen rect at alpha 0 still costs a draw call and fill rate
	buffs.queue_redraw()

func _update_story(delta: float) -> void:
	var blocked := overlays_open() or (_sub_on_top and banner.visible)
	if not _lines.is_empty():
		if not blocked:
			var line: Array = _lines[0]
			if sub_name.text != line[0]:
				sub_name.text = line[0]
				sub_name.add_theme_color_override("font_color", Ui.voice(line[0]))
				(sub_panel.get_theme_stylebox("panel") as TicketBox).accent = Ui.voice(line[0])
			sub_text.text = StoryData.with_keys(line[1])
			_line_t += delta
			sub_text.visible_characters = int(_line_t * CHARS_PER_S)
			if _line_t > String(line[1]).length() / CHARS_PER_S + 1.8:
				_lines.pop_front()
				_line_t = 0.0
		sub_panel.visible = not blocked
	else:
		sub_panel.visible = false
	if boss != null and is_instance_valid(boss):
		var h: HealthComponent = boss.get_node("Health")
		boss_bar.value = h.current / h.max_health
		_boss_hold = maxf(_boss_hold - delta, 0.0)
		boss_box.visible = _boss_hold <= 0.0 or h.current < h.max_health
		stagger_bar.value = boss.stagger_ratio()
		if not boss.is_alive():
			set_boss(null)

func _label(text: String, size: int, title: bool = false) -> Label:
	return Ui.label(text, size, Ui.PAPER, title, 6)

func _bar(size: Vector2, col: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = size
	b.size = size
	b.show_percentage = false
	b.add_theme_font_size_override("font_size", 1) # keeps the bar as thin as we ask for
	b.min_value = 0.0
	b.max_value = 1.0
	b.value = 1.0
	b.add_theme_stylebox_override("background", Ui.bar(col, true))
	b.add_theme_stylebox_override("fill", Ui.bar(col, false))
	return b

func bind_player(p: Player) -> void:
	player = p

## One banner at a time; while one runs, up to 2 more wait in line.
func show_banner(text: String, seconds: float = 2.0) -> void:
	if _banner_left > 0.0:
		if _banner_queue.size() < 2:
			_banner_queue.append([text, seconds])
		return
	_start_banner(text, seconds)

func _start_banner(text: String, seconds: float) -> void:
	banner.text = text
	banner.modulate.a = 1.0
	banner.visible = not overlays_open()
	_banner_left = seconds

func hide_banner_now() -> void:
	_banner_left = 0.0
	_banner_queue.clear()
	banner.text = ""
	banner.modulate.a = 0.0
	banner.visible = false

## Pause / shop screens call these (group "hud") so subtitles and banners hide behind them.
func push_modal(m: Node) -> void:
	if not _modals.has(m):
		_modals.append(m)
	_apply_modal()

func pop_modal(m: Node) -> void:
	_modals.erase(m)
	_apply_modal()

func overlays_open() -> bool:
	return not _modals.is_empty() or clear_panel.visible

func _apply_modal() -> void:
	var blocked := overlays_open()
	if blocked or _lines.is_empty():
		sub_panel.visible = false
	banner.visible = not blocked and _banner_left > 0.0

func set_wave_text(text: String) -> void:
	wave_label.text = text

func show_clear(text: String) -> void:
	clear_text.text = text
	if slip != null and is_instance_valid(slip):
		slip.free()
	slip = Receipt.print_on(text)
	clear_box.add_child(slip)
	clear_box.move_child(slip, 0)
	_centre_clear.call_deferred()
	clear_panel.visible = true
	_apply_modal()

## The receipt changes length: shrink the paper to it and put it back in the middle.
func _centre_clear() -> void:
	clear_panel.reset_size()
	clear_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

func hide_clear() -> void:
	clear_panel.visible = false
	if clear_button != null and is_instance_valid(clear_button):
		clear_button.queue_free()
	clear_button = null
	_apply_modal()

func _on_rank_changed(_r: String) -> void:
	var up := StyleMeter.rank_index > _last_rank
	_last_rank = StyleMeter.rank_index
	rank_label.pivot_offset = rank_label.size * 0.5
	if up:
		rank_label.scale = Vector2(1.5, 1.5)
		create_tween().tween_property(rank_label, "scale", Vector2.ONE, 0.25)

func _process(delta: float) -> void:
	var blocked := overlays_open()
	if not blocked and _banner_left > 0.0:
		_banner_left -= delta
		if _banner_left < 0.5:
			banner.modulate.a = maxf(_banner_left / 0.5, 0.0)
		if _banner_left <= 0.0:
			_banner_left = 0.0
			banner.modulate.a = 0.0
			if not _banner_queue.is_empty():
				var nx: Array = _banner_queue.pop_front()
				_start_banner(nx[0], nx[1])
	banner.visible = not blocked and _banner_left > 0.0
	if player != null and is_instance_valid(player):
		var h := player.health
		hp_bar.value = h.current / h.max_health
		hp_label.text = "HP  %d / %d" % [ceili(h.current), int(h.max_health)]
		(hp_bar.get_theme_stylebox("fill") as TicketBox).fill = Ui.LIFE if hp_bar.value > 0.5 else (Ui.BRASS if hp_bar.value > 0.25 else Ui.DEBT)
	var ri := StyleMeter.rank_index
	if rank_label.text != StyleMeter.rank():
		rank_label.text = StyleMeter.rank()
		rank_label.add_theme_font_size_override("font_size", [76, 76, 56, 41][rank_label.text.length()])
	rank_label.add_theme_color_override("font_color", RANK_COLORS[ri])
	rank_dial.set_state(RANK_COLORS[ri], StyleMeter.progress_to_next())
	pts_label.text = "%d pts" % int(StyleMeter.points)
	_update_lock_bar()
	_update_story(delta)
	_place_banner()
	_update_time(delta)
	_update_perf()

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
	lock_bar.size = Vector2(96, 8)   # stays thin whatever the theme asks for
	lock_bar.value = hc.current / hc.max_health
	lock_bar.position = cam.unproject_position(head) - Vector2(lock_bar.size.x * 0.5, 0)

## Gate helper (tests/sim/sim_hud.gd + tools/shot/shot_hud.gd): fills every HUD slot at once.
func debug_stress() -> void:
	hide_banner_now()
	show_banner("STRESS BANNER ONE", 2.0)
	show_banner("STRESS BANNER TWO", 2.0)
	show_banner("STRESS BANNER THREE", 2.0)
	show_banner("STRESS BANNER FOUR", 2.0)
	say([["MARA", "This is a stress subtitle line. It is long enough to wrap onto a second line inside the panel."],
		["ITO", "Second line waits its turn."]])
	set_objective("Go through the south arch")
	set_wave_text("Arena 1   Wave 2/4   Enemies 5")
	set_timer(12.0, 20.0)
	if Loot.current != null and is_instance_valid(Loot.current):
		Loot.current.active["rush"] = 15.0
		Loot.current.active["grace"] = 20.0
	if player != null and is_instance_valid(player):
		var at := player.global_position
		PopText.spawn(get_tree().current_scene, at + Vector3(0, 2.2, 0), "OVERTIME", Color(1.0, 0.85, 0.2))
		PopText.spawn(get_tree().current_scene, at + Vector3(0.3, 2.5, 0), "+25", Color(0.3, 1.0, 0.45))
		PopText.spawn(get_tree().current_scene, at + Vector3(-0.3, 2.8, 0), "RETURNED", Color(0.3, 1.0, 1.0))
