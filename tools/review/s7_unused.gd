extends SceneTree
# Lists which of the given pictures nothing in the project depends on. Read-only.
func _init() -> void:
	var listed: PackedStringArray = []
	for l in FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]).split("\n"):
		if l.strip_edges().begins_with("assets/"):
			listed.append("res://" + l.strip_edges())
	var used := {}
	var stack: Array[String] = ["res://"]
	while not stack.is_empty():
		var d: String = stack.pop_back()
		for sub in DirAccess.get_directories_at(d):
			if not sub.begins_with(".") and not sub in ["docs", "build"]:
				stack.append(d.path_join(sub))
		for f in DirAccess.get_files_at(d):
			var p := d.path_join(f)
			if f.get_extension() in ["glb", "gltf", "tscn", "tres", "res", "material", "gdshader"]:
				for dep in ResourceLoader.get_dependencies(p):
					used[dep.get_slice("::", 2) if "::" in dep else dep] = p
			elif f.get_extension() == "gd":
				for l in listed:
					if FileAccess.get_file_as_string(p).contains(l.get_file()):
						used[l] = p
	var hit := 0
	for l in listed:
		if used.has(l):
			hit += 1
			print("USED ", l, " by ", used[l])
	print("listed=%d used=%d deps_seen=%d" % [listed.size(), hit, used.size()])
	quit()
