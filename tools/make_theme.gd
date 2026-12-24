extends SceneTree
## One-off: godot --headless --path . --script tools/make_theme.gd   Saves the project theme (font only; Ui.install() adds the boxes).
func _init() -> void:
	var t := Theme.new()
	t.default_font = load("res://assets/fonts/BorrowedTime-Text.ttf")
	t.default_font_size = 18
	quit(ResourceSaver.save(t, "res://ui/theme/game_theme.tres"))
