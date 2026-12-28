extends Node
## Save/load (user://save.json). Headless runs (tests, bots) never touch the real save.
const TS := preload("res://data/touch/touch_settings.gd")
const STORAGE := preload("res://core/save_storage.gd")
signal saved
signal loaded
const PATH := "user://save.json"
var model := SaveModel.new()
var persist: bool = true

func _ready() -> void:
	Ui.install()
	GraphicsQuality.install(self)
	persist = DisplayServer.get_name() != "headless"
	if persist:
		var d: Variant = STORAGE.read_snapshot(PATH)
		if d is Dictionary:
			model.from_dict(d)
	TS.from_dict(model.touch)   # old saves without "touch" keep the defaults
	Music.set_volumes(model.music_vol, model.sound_vol)
	loaded.emit()

func write() -> void:
	model.touch = TS.to_dict()
	if persist:
		var err := STORAGE.write_snapshot(PATH, model.to_dict())
		if err != OK:
			# Keep the last complete save instead of truncating it. The current
			# in-memory progress remains available for a later successful retry.
			push_warning("Save could not be written (%s); prior save retained." % error_string(err))
			return
	saved.emit()


func reset() -> void:
	model = SaveModel.new()
	TS.reset()

## New game: everything back to the start, except how the thumbs like their buttons.
func new_game() -> void:
	var old := model
	model = SaveModel.new()
	model.touch = old.touch
	model.music_vol = old.music_vol
	model.sound_vol = old.sound_vol
	write()

func buy(id: String) -> bool:
	if not model.buy(id):
		return false
	write()
	return true

func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_F9 and OS.is_debug_build():
		model.chips += 1000   # test money, debug builds only
		write()
