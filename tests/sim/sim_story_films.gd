extends Node
## Run all nine *actual* campaign films using their production captions and
## models. Check every caption, camera transform, shot, cue and return state.
const HUB := preload("res://data/story/hub_story.tres")
const FINALE := preload("res://data/story/mission_05_story.tres")
const MISSIONS := ["01", "02", "03", "10", "12"]
var failures: Array[String] = []

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.persist = false
	var films: Array = [["res://ui/memory/prologue.tscn", HUB.lines["opening"]]]
	for m in MISSIONS:
		var d := load("res://data/story/mission_%s_story.tres" % m) as StoryData
		films.append([d.memory_scene, d.memory_lines])
	films.append(["res://ui/memory/ending_city.tscn", FINALE.lines["ending_restored"]])
	films.append(["res://ui/memory/ending_table.tscn", FINALE.lines["ending_table"]])
	films.append(["res://ui/memory/ending_extra.tscn", FINALE.lines["ending_extra"]])
	var lines_seen := 0
	var actions_seen := 0
	var action_props := {"memory_m2.tscn": {1:"orange"}, "memory_workshop.tscn": {4:"cloth"}, "memory_plan.tscn": {13:"spark0"}, "ending_city.tscn": {1:"transfer", 2:"transfer", 3:"transfer"}, "ending_table.tscn": {6:"bowl"}, "ending_extra.tscn": {8:"orange"}}
	for f in films:
		var name: String = f[0].get_file()
		var mem := (load(f[0]) as PackedScene).instantiate() as MemoryPlayer
		var done: Array = []
		var was_3d_disabled := get_viewport().disable_3d
		mem.captions = f[1]
		mem.finished.connect(func(skipped: bool) -> void: done.append(skipped))
		add_child(mem)
		check(get_tree().paused and mem.running, name + ": scene not active")
		check(mem.set_node != null and mem._cam.current, name + ": no world/camera")
		check(mem._starts.size() == mem.captions.size(), name + ": caption count mismatch")
		var prev := -1
		for sh in mem.shots:
			check(sh[0] > prev and sh[0] < mem.captions.size(), name + ": bad shot index")
			prev = sh[0]
		for i in mem.captions.size():
			# Exercise normal playback at each caption's presentation time.
			mem.t = mem._starts[i] + 0.2
			mem._update()
			await get_tree().process_frame
			check(mem._shown == i, name + ": missing beat %d" % i)
			if mem.silent_beats.has(i):
				check(not mem._cap.visible and mem._cap.text == "", name + ": visual direction exposed %d" % i)
			else:
				check(mem._cap.visible and mem._cap.text.contains(mem.captions[i][1]), name + ": missing dialogue %d" % i)
			check(mem._cam.fov >= 28.0 and mem._cam.fov <= 65.0, name + ": invalid lens")
			check(mem._direction != null, name + ": choreography controller absent")
			check(mem._cam.transform.is_finite(), name + ": invalid camera %d" % i)
			check(mem._fade.color.a < 0.01, name + ": caption obscured by fade")
			var cues: Dictionary = action_props.get(name,{})
			if cues.has(i) and mem._direction != null:
				var props: Dictionary = mem._direction.get("props")
				var prop := props.get(cues[i]) as Node3D
				check(is_instance_valid(prop), name + ": missing physical prop")
				if is_instance_valid(prop):
					mem._direction.call("tick",i,0.18)
					var a := prop.position
					mem._direction.call("tick",i,0.85)
					check(prop.visible and prop.position.distance_to(a) > 0.035, name + ": action did not animate %d" % i)
					var beat_end := mem._starts[i+1] if i+1<mem._starts.size() else mem.duration_s-MemoryPlayer.FADE_S
					mem.t=lerpf(mem._starts[i],beat_end,0.5)
					mem._update()
					check(mem._cam.is_position_in_frustum(prop.global_position), name + ": action outside frame %d" % i)
					actions_seen += 1
			lines_seen += 1
		mem.t = mem.duration_s - 0.01
		await get_tree().process_frame
		await get_tree().process_frame
		check(done == [false] and not get_tree().paused, name + ": no clean natural finish")
		check(get_viewport().disable_3d == was_3d_disabled, name + ": main viewport was not restored")
		Ambience.scene_over()
		await get_tree().process_frame
		check(not is_instance_valid(mem), name + ": not freed")
		print("FILM PASS ", name, " captions=", f[1].size())
	check(actions_seen == 8, "expected all eight prop trajectories")
	for f in failures:
		print("SIM FAIL: ", f)
	if failures.is_empty():
		print("SIM PASS story films (", films.size(), " films, ", lines_seen, " captions)")
	get_tree().quit(0 if failures.is_empty() else 1)
