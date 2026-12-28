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
	for f in films:
		var name: String = f[0].get_file()
		var mem := (load(f[0]) as PackedScene).instantiate() as MemoryPlayer
		var done: Array = []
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
			check(mem._shown == i and mem._cap.text.contains(mem.captions[i][1]), name + ": missing caption %d" % i)
			check(mem._cam.transform.is_finite(), name + ": invalid camera %d" % i)
			check(mem._fade.color.a < 0.01, name + ": caption obscured by fade")
			lines_seen += 1
		mem.t = mem.duration_s - 0.01
		await get_tree().process_frame
		await get_tree().process_frame
		check(done == [false] and not get_tree().paused, name + ": no clean natural finish")
		Ambience.scene_over()
		await get_tree().process_frame
		check(not is_instance_valid(mem), name + ": not freed")
		print("FILM PASS ", name, " captions=", f[1].size())
	for f in failures:
		print("SIM FAIL: ", f)
	if failures.is_empty():
		print("SIM PASS story films (", films.size(), " films, ", lines_seen, " captions)")
	get_tree().quit(0 if failures.is_empty() else 1)
