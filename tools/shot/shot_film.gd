extends Node
## Pictures of a memory / ending film, one per caption. FILM=scene name, TEXT=story file:beat ("mission_05:ending_extra",
## "mission_10:memory", "hub:opening"), SHOT_OUT=folder.
func _ready() -> void:
	Save.persist = false
	var t := OS.get_environment("TEXT").split(":")
	var st := load("res://data/story/%s_story.tres" % t[0]) as StoryData
	var mem := (load("res://ui/memory/%s.tscn" % OS.get_environment("FILM")) as PackedScene).instantiate() as MemoryPlayer
	mem.captions = st.memory_lines if t[1] == "memory" else st.lines[t[1]]
	add_child(mem)
	for i in mem.captions.size():
		for k in 8:
			await get_tree().process_frame
		if mem == null or not is_instance_valid(mem):
			break
		mem.t = maxf(mem._starts[i] + 1.3, mem.t)
		for k in 3:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [OS.get_environment("SHOT_OUT"), OS.get_environment("FILM"), i], 0.85)
		if i < mem.captions.size() - 1:
			mem.advance()
	get_tree().quit()
