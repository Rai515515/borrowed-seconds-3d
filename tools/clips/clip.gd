extends "res://tools/playtest_bot/bot.gd"
## Movie Maker clips driven by the playtest bot (never touches the real save).
## godot --path . res://tools/clips/clip.tscn --write-movie build/clips/x.avi --fixed-fps 30
## env CLIP=mission (default) or boss; BOT_MAXT = length in seconds.

func _ready() -> void:
	Save.persist = false
	Save.reset()
	skill_dodge_chance = 0.95
	reaction_jitter = 0.03
	seed_value = 11
	max_time_s = 90.0
	super()
	if OS.get_environment("CLIP") == "boss":
		mc.current_arena = 2
		mc.next_arena = 9
		player.global_position = Vector3(0, 0.1, -72)
		mc.story.start_boss()

func finish() -> void:
	get_tree().quit()
