extends SceneTree
## One-off: godot --headless --path . --script tools/make_anim_library3.gd
## Saves the boss, gauntlet and memory clips (B3_*) as a third shared library. "_Loop" clips are set looping.
func _init() -> void:
	var inst := (load("res://assets/models/anims/bs3d_anims_b3.glb") as PackedScene).instantiate()
	var ap := inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var out := AnimationLibrary.new()
	for n in ap.get_animation_list():
		var a := ap.get_animation(n).duplicate() as Animation
		var name_ := String(n).get_slice("/", String(n).get_slice_count("/") - 1)
		if not name_.begins_with("B3_"):
			continue
		if name_.ends_with("_Loop") or name_.contains("_Idle"):
			a.loop_mode = Animation.LOOP_LINEAR
		out.add_animation(name_, a)
		print("%s %.2f loop=%d track0=%s" % [name_, a.length, a.loop_mode, a.track_get_path(0)])
	var err := ResourceSaver.save(out, "res://assets/models/b3_library.res")
	print("saved: err=%d clips=%d" % [err, out.get_animation_list().size()])
	inst.free()
	quit(err)
