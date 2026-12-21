extends "res://tools/playtest_bot/bot.gd"
## Review tool (needs a window). The playtest bot plays Mission 1 and this takes screenshots from the REAL game camera.
##   REVIEW_OUT=build/review/before godot --path . --resolution 1280x576 --audio-driver Dummy res://tools/review/capture_bot.tscn
## Shots: m1_start, per arena: fight_a<N>_<k> (mid-fight), windup_a<N>_<k> (an enemy is telegraphing), boss_*, rank screen.
var out_dir: String = "res://build/review/before"
var shots_taken: Dictionary = {}
var last_shot_frame: int = -999
var arena_frame0: int = 0

func _ready() -> void:
	Save.persist = false
	Save.reset()
	skill_dodge_chance = 0.95
	reaction_jitter = 0.03
	seed_value = 11
	max_time_s = 600.0
	if OS.get_environment("REVIEW_OUT") != "":
		out_dir = "res://" + OS.get_environment("REVIEW_OUT")
	DirAccess.make_dir_recursive_absolute(out_dir)
	DisplayServer.window_set_size(Vector2i(1600, 720))   # phone landscape, 20:9
	super()
	mc.arena_started.connect(func(_a: int) -> void: arena_frame0 = frame)

func snap(n: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, n])
	shots_taken[n] = true
	last_shot_frame = frame
	print("SHOT ", n, " t=", snappedf(tsec, 0.1), " state=", mc.state)

func want(n: String) -> bool:
	return not shots_taken.has(n) and frame - last_shot_frame > 45

func _physics_process(d: float) -> void:
	super(d)
	if frame == 80:
		snap("m1_start")
	var a := mc.current_arena + 1
	var boss := is_instance_valid(mc.story.boss)
	if mc.state == &"arena" and not boss:
		for k in 3:
			if frame - arena_frame0 == 240 + k * 420 and want("fight_a%d_%d" % [a, k]):
				snap("fight_a%d_%d" % [a, k])
		for c in clockers():
			if c.state_name == &"windup" and not (c is Courier):
				for k in 3:
					if want("windup_a%d_%d" % [a, k]):
						snap("windup_a%d_%d" % [a, k])
						break
				break
	if boss:
		var b: Clocker = mc.story.boss
		if want("boss_0") and frame % 10 == 0:
			snap("boss_0")
		if b.state_name == &"windup":
			for k in 3:
				if want("boss_windup_%d" % k):
					snap("boss_windup_%d" % k)
					break
	if mc.state == &"between" and want("alley_%d" % mc.next_arena) and frame % 30 == 0:
		snap("alley_%d" % mc.next_arena)
	if mc.state == &"done" and frame - int(rep.get("_end_frame", frame)) == 60:
		snap("rank_screen")
	if want("hp_low") and player.health.current < 30.0 and mc.state == &"arena":
		snap("hp_low")
	if want("debt") and TimeDebt.debt > 2.0:
		snap("debt_hud")
