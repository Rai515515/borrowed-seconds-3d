extends SceneTree
## Dev tool: for each attack clip, when does the blade tip move fastest (= the visible hit) and where is it then.
## godot --headless --path . --script tools/measure_hits.gd
func _init() -> void:
	var inst := (load("res://assets/models/debtor/bs3d_hero_debtor.glb") as PackedScene).instantiate() as Node3D
	root.add_child(inst)
	var ap := AnimationPlayer.new()
	inst.add_child(ap)
	ap.add_animation_library(&"", load("res://assets/models/ual_library.res"))
	ap.add_animation_library(&"u2", load("res://assets/models/ual2_library.res"))
	var sk := inst.find_child("Skeleton3D", true, false) as Skeleton3D
	var hand := sk.find_bone("DEF-hand.R")
	var clips := ["u2/U2_Sword_Regular_C"]
	await process_frame
	for c in clips:
		var a := ap.get_animation(c)
		ap.play(c)
		var prev := Vector3.ZERO
		var out: Array = []
		var t := 0.0
		while t <= a.length + 0.001:
			ap.seek(t, true)
			sk.force_update_all_bone_transforms()
			var x := sk.get_bone_global_pose(hand)
			var tip := x.origin + x.basis.y.normalized() * 0.9   # roughly along the blade
			if t > 0.0:
				out.append([t, (tip - prev).length() * 30.0, tip.y])
			prev = tip
			t += 1.0 / 30.0
		var peak := 0.0
		for s in out:
			peak = maxf(peak, s[1])
		var bursts := ""
		for i in out.size():
			var s: Array = out[i]
			if s[1] > peak * 0.55 and (i == 0 or s[1] >= out[i - 1][1]) and (i == out.size() - 1 or s[1] > out[i + 1][1]):
				bursts += " %.2fs(v%.0f,y%.1f)" % [s[0], s[1], s[2]]
		print("%s len %.2f hits:%s" % [c, a.length, bursts])
		var ys := ""
		for s in out:
			ys += " %.2f:%.1f/%.0f" % [s[0], s[2], s[1]]
		print(ys)
	quit()
