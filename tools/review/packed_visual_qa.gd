extends SceneTree
## QA of production scenes from the exact exported game pack, not a screenshot mock.
## Run with a working display, --main-pack PATH, --script this script and BS3D_QA_OUTPUT.
## Headless mode still validates all nine films and their 79 beats.
var failures: Array[String] = []
var out_dir: String
var render: bool
var host: Node

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, msg: String) -> void:
	if not ok:
		failures.append(msg)
		print("QA FAIL: ", msg)

func frames(n: int) -> void:
	for i in n:
		await process_frame

func snap(label: String) -> void:
	if not render:
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	check(img != null and img.get_width() > 200 and img.get_height() > 100, "valid framebuffer: " + label)
	if img != null and img.get_width() > 200:
		check(img.save_png(out_dir.path_join(label + ".png")) == OK, "saved framebuffer: " + label)
		print("RENDER ", label, " ", img.get_size())

func _run() -> void:
	render = DisplayServer.get_name() != "headless"
	out_dir = OS.get_environment("BS3D_QA_OUTPUT")
	if render:
		if out_dir.is_empty():
			print("QA FAIL: set BS3D_QA_OUTPUT to a writable directory")
			quit(1)
			return
		DirAccess.make_dir_recursive_absolute(out_dir)
	var save := root.get_node("Save")
	save.persist = false
	save.reset()
	host = Node.new()
	host.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(host)
	var title := (load("res://ui/title/title.tscn") as PackedScene).instantiate()
	host.add_child(title)
	await frames(8)
	check(title.menu.get_child_count() >= 4, "production title controls loaded")
	await snap("title")
	title.queue_free()
	await frames(3)

	var hub = load("res://data/story/hub_story.tres")
	var finale = load("res://data/story/mission_05_story.tres")
	var films: Array = [["res://ui/memory/prologue.tscn", hub.lines["opening"], 1]]
	for m in ["01", "02", "03", "10", "12"]:
		var data = load("res://data/story/mission_%s_story.tres" % m)
		films.append([data.memory_scene, data.memory_lines, mini(2, data.memory_lines.size()-1)])
	films.append(["res://ui/memory/ending_city.tscn", finale.lines["ending_restored"], 2])
	films.append(["res://ui/memory/ending_table.tscn", finale.lines["ending_table"], 6])
	films.append(["res://ui/memory/ending_extra.tscn", finale.lines["ending_extra"], 4])
	var total := 0
	for f in films:
		var name: String = String(f[0]).get_file().get_basename()
		var mem = (load(f[0]) as PackedScene).instantiate()
		mem.captions = f[1]
		var previous = root.disable_3d
		host.add_child(mem)
		mem.set_process(false)
		await frames(2)
		check(mem.running and paused and mem._cam.current, name + " starts")
		for i in mem.captions.size():
			var end: float = mem._starts[i+1] if i+1 < mem._starts.size() else mem.duration_s - 0.8
			mem.t = lerpf(mem._starts[i], end, 0.55)
			mem._update()
			check(mem._shown == i and mem._cam.transform.is_finite(), name + " beat " + str(i))
			if mem.silent_beats.has(i):
				check(not mem._cap.visible and mem._cap.text.is_empty(), name + " visual-only beat")
			else:
				check(mem._cap.visible, name + " dialogue visible")
			# Render a genuine mid-shot still, after the character/prop pose has updated.
			if i == f[2]:
				await frames(2)
				await snap(name)
			total += 1
		mem._end(false)
		await frames(2)
		check(not paused and root.disable_3d == previous and not is_instance_valid(mem), name + " returns cleanly")
		print("FILM QA ",name)
	check(total == 79, "79 production beats")
	var mission := (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	host.add_child(mission)
	await frames(12)
	check(mission.has_node("Player") and mission.has_node("Hud"), "packed mission scene loaded")
	await snap("mission1")
	mission.queue_free()
	await frames(3)
	print("PACK QA ", "PASS" if failures.is_empty() else "FAIL", " films=", films.size(), " beats=", total, " rendered=", render, " failures=", failures.size())
	quit(0 if failures.is_empty() else 1)
