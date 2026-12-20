class_name TouchContextButton
extends CanvasLayer
## Touch-only context button (Draft 3 H6): it appears only while an interact prompt shows, and
## pressing it is the same as pressing interact (E / pad Y).
signal pressed
var button: Button
var force_show: bool = false      # tests set this: headless has no touchscreen

func _ready() -> void:
	layer = 12
	button = Button.new()
	button.visible = false
	button.text = "Interact"
	button.custom_minimum_size = Vector2(190, 64)
	button.add_theme_font_size_override("font_size", 22)
	button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	button.offset_left = -230
	button.offset_top = -190
	button.offset_right = -40
	button.offset_bottom = -126
	button.pressed.connect(func() -> void: pressed.emit())
	add_child(button)

func show_prompt(target_name: String) -> void:
	if button == null:
		return
	button.text = target_name
	button.visible = force_show or DisplayServer.is_touchscreen_available()

func hide_prompt() -> void:
	if button != null:
		button.visible = false
