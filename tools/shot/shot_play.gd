extends Node
## A picture every SHOT_EVERY game seconds while the bot plays (BOT_* variables as usual). Rendering is off in between,
## so a whole mission takes a couple of minutes even without a graphics card. Saves to $SHOT_OUT.
var out := OS.get_environment("SHOT_OUT")
var every := 240
var f := 0
var n := 0
var bot: Node

func _ready() -> void:
	if OS.get_environment("SHOT_EVERY") != "":
		every = int(float(OS.get_environment("SHOT_EVERY")) * 60.0)
	bot = (load("res://tools/playtest_bot/bot.tscn") as PackedScene).instantiate()
	add_child(bot)
	RenderingServer.render_loop_enabled = false

func _process(_d: float) -> void:
	f += 1
	var k := f % every
	if k == every - 3:
		RenderingServer.render_loop_enabled = true
	elif k == 0:
		var img := get_viewport().get_texture().get_image()
		img.resize(640, 360)
		img.save_jpg("%s/f%04d.jpg" % [out, n], 0.8)
		n += 1
		RenderingServer.render_loop_enabled = false
