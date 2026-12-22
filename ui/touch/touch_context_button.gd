class_name TouchContextButton
extends CanvasLayer
## Touch-only context button (Draft 3 H6): it appears only while an interact prompt shows, and
## pressing it is the same as pressing interact (E / pad Y).
signal pressed
var button: Button
const TouchControlsRef := preload("res://ui/touch/touch_controls.gd")
const TouchSettingsRef := preload("res://data/touch/touch_settings.gd")
var force_show: bool = false      # tests set this: headless has no touchscreen

func _ready() -> void:
	layer = 12
	button = Button.new()
	button.visible = false
	button.text = "Interact"
	button.custom_minimum_size = Vector2(190, 64)
	button.add_theme_font_size_override("font_size", 22)
	button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.1, 0.8, 1.0, 0.45) if st == "pressed" else Color(0.03, 0.06, 0.14, 0.5)
		sb.border_color = Color(0.3, 0.95, 1.0, 0.8)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(40)
		button.add_theme_stylebox_override(st, sb)
	button.pressed.connect(func() -> void: pressed.emit())
	add_child(button)

func show_prompt(target_name: String) -> void:
	if button == null:
		return
	button.text = target_name
	_place()
	var tc := get_tree().get_first_node_in_group("touch_controls")
	var layer_on: bool = tc != null and bool(tc.get("shown"))
	button.visible = force_show or layer_on or (DisplayServer.is_touchscreen_available() and tc == null)

## Same spot as the touch layer's layout (above Jump), at least 12 mm wide.
func _place() -> void:
	var vp := get_viewport().get_visible_rect().size
	var um := TouchControlsRef.px_per_mm(vp, get_window().size)
	var d := TouchControlsRef.layout(vp.x, vp.y, um, TouchSettingsRef.MARGIN_PX, false)
	var r: Rect2 = d["interact"]["rect"]
	var tc := get_tree().get_first_node_in_group("touch_controls")
	if tc != null and tc.get("rects").has("interact"):
		r = tc.get("rects")["interact"]["rect"]
	button.position = r.position
	button.custom_minimum_size = r.size
	button.size = r.size

func hide_prompt() -> void:
	if button != null:
		button.visible = false
