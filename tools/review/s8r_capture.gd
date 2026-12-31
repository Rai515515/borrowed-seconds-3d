extends "res://tools/playtest_bot/bot.gd"
## Footage capture (dev tool). The playtest bot plays Mission 1 while films and conversations are tapped through at
## reading speed. Run with --write-movie so picture and game sound are recorded together.
const TAP_S := 2.6
var _tap_t := 0.0

func _ready() -> void:
	Save.persist = false
	Save.reset()
	super._ready()

func _process(delta: float) -> void:
	var talk := get_tree().get_first_node_in_group("talk_scene") as TalkScene
	if talk == null or talk.done:
		_tap_t = 0.0
		return
	_tap_t += delta
	if _tap_t >= TAP_S:
		_tap_t = 0.0
		talk.advance()
		talk.advance()
