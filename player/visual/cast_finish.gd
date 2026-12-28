extends RefCounted
## Reuse a tiny skinned garment mesh on its wearer's animated skeleton.
## Each finish adds ONE surface; all instances share the immutable mesh and skin.
const DEX := "res://assets/models/debtor/bs3d_dexter_fitted_trim.glb"
const MARA := "res://assets/models/npc_mara_real/bs3d_mara_fitted_trim.glb"
static var _cache: Dictionary = {}

static func attach(model: Node3D) -> MeshInstance3D:
	var path := model.scene_file_path
	var finish: String = DEX if path.contains("/debtor/bs3d_hero_debtor") else (MARA if path.contains("/npc_mara_real/bs3d_npc_mara_real") else "")
	if finish.is_empty():
		return null
	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		return null
	if not _cache.has(finish):
		var packed := load(finish) as PackedScene
		if packed == null:
			return null
		var sample := packed.instantiate()
		var source: MeshInstance3D
		for node in sample.find_children("*", "MeshInstance3D", true, false):
			if (node as MeshInstance3D).mesh != null:
				source = node as MeshInstance3D
				break
		if source != null and source.skin != null:
			_cache[finish] = [source.mesh, source.skin, source.transform]
		sample.free()
	if not _cache.has(finish):
		return null
	var instance := MeshInstance3D.new()
	instance.name = "FittedGarment"
	instance.mesh = _cache[finish][0] as Mesh
	instance.skin = _cache[finish][1] as Skin
	instance.transform = _cache[finish][2] as Transform3D
	instance.skeleton = NodePath("..")
	skeleton.add_child(instance)
	return instance
