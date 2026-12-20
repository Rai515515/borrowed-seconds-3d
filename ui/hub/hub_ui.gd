class_name HubUi
extends CanvasLayer
## Hub-only UI (Draft 3): the current objective line. No combat HUD in the Night Market.
var objective: Label

func _ready() -> void:
	layer = 10
	objective = Label.new()
	objective.add_theme_font_size_override("font_size", 20)
	objective.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	objective.add_theme_constant_override("outline_size", 6)
	objective.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	objective.position = Vector2(20, 16)
	objective.visible = false
	add_child(objective)

func set_objective(text: String) -> void:
	objective.text = text
	objective.visible = text != ""
