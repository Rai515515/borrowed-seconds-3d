extends SceneTree
## Run against a packed build with a display (sound is not loaded headless): godot --main-pack game.pck --script <this> -- [plain|clockout]
## Repeat the run: the leak is a race, so repeat. S6, 31 Dec 2026: plain quit() leaked in 5 of 8 runs, CLOCK OUT in 0 of 8.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.get_node("Save").persist = false
	var t = (load("res://ui/title/title.tscn") as PackedScene).instantiate()
	root.add_child(t)
	for i in 60: await process_frame
	var n := root.find_children("*", "AudioStreamPlayer", true, false).filter(func(p): return p.playing).size()
	print("PLAYING ", n)
	if "plain" in OS.get_cmdline_user_args():
		quit()
		return
	for b in t.find_children("*", "Button", true, false):
		if "title" in b and b.title == "CLOCK OUT":
			b.pressed.emit()
			return
	print("NO BUTTON")
	quit()
