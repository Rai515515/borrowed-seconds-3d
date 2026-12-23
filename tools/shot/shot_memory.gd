extends Node
## Dev helper (needs a window): pictures of the Mission 1 memory at the start, middle and end of the push.
var mem: MemoryPlayer
var frame := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute("res://docs/screens/draft3/memory")
	mem = (load("res://ui/memory/memory_m1.tscn") as PackedScene).instantiate()
	add_child(mem)

func _process(_d: float) -> void:
	frame += 1
	if frame in [60, 360, 660]:
		var n := frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://docs/screens/draft3/memory/m1_%d.png" % n)
	if frame == 670:
		get_tree().quit()
