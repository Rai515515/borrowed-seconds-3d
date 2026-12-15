extends SceneTree
## One-off: godot --headless --path . --script tools/make_anim_library.gd
## Saves the 46 UAL clips from ual1.glb as a shared AnimationLibrary (res://assets/models/ual_library.res)
## so Debtor and Clocker (same 53-bone UAL skeleton) can play them without carrying the mannequin.
func _init() -> void:
	var inst := (load("res://assets/third_party/quaternius_ual/ual1.glb") as PackedScene).instantiate()
	var ap := inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var lib := ap.get_animation_library(&"")
	var err := ResourceSaver.save(lib, "res://assets/models/ual_library.res")
	print("saved library: err=%d clips=%d" % [err, lib.get_animation_list().size()])
	inst.free()
	quit(err)
