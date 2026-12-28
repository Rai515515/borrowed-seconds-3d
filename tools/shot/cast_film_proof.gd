extends SceneTree
## Run as an external script with --path GAME, --script /ABS/cast_film_proof.gd.
## Capture the actual production film camera/animated cast, not a studio proxy.
func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	root.get_node("Save").set("persist", false)
	var out := OS.get_environment("CAST_PROOF_DIR")
	DirAccess.make_dir_recursive_absolute(out)
	var title := (load("res://ui/title/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	for i in 5:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("title.png"))
	title.queue_free()
	await process_frame
	for spec in [["prologue","hub","opening",[1,3]],["memory_workshop","mission_10","memory",[1,2,3,4]],["ending_extra","mission_05","ending_extra",[3,4,6]]]:
		var story := load("res://data/story/%s_story.tres" % spec[1])
		var mem := (load("res://ui/memory/%s.tscn" % spec[0]) as PackedScene).instantiate()
		mem.set("captions",story.get("memory_lines") if spec[2]=="memory" else (story.get("lines") as Dictionary)[spec[2]])
		root.add_child(mem)
		mem.set_process(false)
		for i in spec[3]:
			var arr: Array = mem.get("_starts")
			var a := float(arr[i])
			var b := float(arr[i+1]) if i+1<arr.size() else float(mem.get("duration_s"))-.5
			mem.set("t",lerpf(a,b,0.5))
			mem.call("_update")
			for k in 4:await process_frame
			await RenderingServer.frame_post_draw
			var picture := root.get_texture().get_image()
			if picture==null or picture.is_empty():
				push_error("Renderer gave no pixels");quit(1);return
			picture.save_png(out.path_join("%s-%02d.png" % [spec[0],i]))
			print("CAPTURED ",spec[0],"/",i," ",picture.get_size())
		mem.call("_end",true)
		await process_frame
	quit()
