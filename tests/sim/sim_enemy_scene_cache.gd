extends Node
var failures: int = 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		print("SIM FAIL ", message)

func _ready() -> void:
	var spawner := WaveSpawner.new()
	add_child(spawner)
	var data := MissionWaves.new()
	data.arenas = [[PackedStringArray(["clocker", "rusher+", "clocker"])]]
	data.hold_arena = 0
	data.hold_mix = PackedStringArray(["winder"])
	data.hold_elite = "bailiff"
	data.ambushes = [[2, [["pinger", 0, 0]]]]
	spawner.waves = data
	check(spawner.roster_scene_ids() == ["bailiff", "clocker", "pinger", "rusher", "winder"], "prime includes hold, ambush and elite aliases exactly once")
	check(spawner.prime_enemy_scenes() == 5, "only used roster retained")
	check(spawner._scene_for("rusher+") == spawner._scene_for("rusher"), "elite alias same scene")
	check(spawner._scene_for("clocker") != null, "actual enemy scene loaded")
	check(spawner.get_child_count() == 0 and spawner.alive.is_empty(), "prewarm instantiates no actors")
	check(spawner.prime_enemy_scenes() == 5, "repeat retains exact cache")
	data.hold_arena = -1
	check(spawner.roster_scene_ids() == ["clocker", "pinger", "rusher"], "inactive hold excluded")
	check(spawner._scene_for("skipper") != null and spawner._scene_cache.size() == 6, "boss/overtime extra can use lazy cache")
	spawner.queue_free()
	await get_tree().process_frame
	if failures == 0:
		print("SIM PASS enemy scene cache")
	get_tree().quit(1 if failures else 0)
