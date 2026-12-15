extends SceneTree
# Usage: godot --headless --path . --script tools/dump_tree.gd -- res://path.glb [maxdepth]
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		print("usage: -- res://file.glb [maxdepth]")
		quit(1)
		return
	var max_depth := 6
	if args.size() > 1:
		max_depth = int(args[1])
	var ps: PackedScene = load(args[0])
	if ps == null:
		print("FAILED to load ", args[0])
		quit(1)
		return
	var root := ps.instantiate()
	_dump(root, 0, max_depth)
	root.free()
	quit(0)

func _dump(n: Node, depth: int, max_depth: int) -> void:
	var extra := ""
	if n is Skeleton3D:
		extra = " bones=%d" % (n as Skeleton3D).get_bone_count()
	elif n is MeshInstance3D:
		var mi := n as MeshInstance3D
		extra = " mesh=%s skin=%s" % [mi.mesh != null, mi.skin != null]
	elif n is Node3D:
		var p := (n as Node3D).position
		extra = " pos=(%.2f,%.2f,%.2f)" % [p.x, p.y, p.z]
	if depth <= max_depth:
		print("  ".repeat(depth), n.name, " [", n.get_class(), "]", extra)
	for c in n.get_children():
		if depth < max_depth:
			_dump(c, depth + 1, max_depth)
