class_name ModelMesh
extends RefCounted
## Meshes out of a prop .glb, loaded once and shared (pickups, shots, crates). `node` = mesh node name, "" = the first.
static var _cache: Dictionary = {}

static func get_mesh(path: String, node: String = "") -> Mesh:
	var key := path + "#" + node
	if not _cache.has(key):
		var root := (load(path) as PackedScene).instantiate()
		var found: Mesh = null
		if root is MeshInstance3D and (node == "" or root.name == node):
			found = (root as MeshInstance3D).mesh
		for n in root.find_children("*", "MeshInstance3D", true, false):
			if found == null and (node == "" or String(n.name) == node):
				found = (n as MeshInstance3D).mesh
		root.free()
		_cache[key] = found
	return _cache[key]
