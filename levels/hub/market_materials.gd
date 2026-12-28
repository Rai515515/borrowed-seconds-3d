extends RefCounted
## Window/sign materials occupy many surfaces: reuse one quiet preset per source.
## Never edit the imported hub materials, and keep story interaction markers untouched.
static func grade_signs(root: Node3D) -> void:
	if root == null:
		return
	var variants: Dictionary = {} # The room owns these; teardown can release their textures.
	for n in root.find_children("*","MeshInstance3D",true,false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if src == null or not src.emission_enabled:
				continue
			var kind := src.resource_name
			if kind not in ["hub_display","env_neon","env_glow","env_props","dr_signs_atlas","dr_vsigns_atlas","hub_changes_glow"]:
				continue
			if not variants.has(src):
				var mat := src.duplicate() as StandardMaterial3D
				mat.resource_name = src.resource_name
				var cap := 0.68 if kind in ["env_neon","env_glow"] else (0.90 if kind=="env_props" else 1.0)
				mat.emission_energy_multiplier = minf(src.emission_energy_multiplier,cap)
				if kind in ["env_neon","env_glow"]:
					mat.emission = src.emission * Color(0.79,0.72,0.63,1.0)
				mat.albedo_color = src.albedo_color * Color(0.86,0.88,0.88,1.0)
				variants[src] = mat
			mi.set_surface_override_material(i,variants[src])
