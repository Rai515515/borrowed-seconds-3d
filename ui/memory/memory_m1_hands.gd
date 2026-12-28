extends Node3D
## Mission 1 memory: the real Book 4 hands model matches the hospital bed.
## Keep the original capsule stand-in as a fallback.
const TOP := 0.80   # mattress height of the hospital vignette

func _ready() -> void:
	var model := load("res://assets/models/vignettes/bs3d_env_vignette_hands.glb") as PackedScene
	if model != null:
		add_child(model.instantiate())
		return
	_build_fallback()

func _build_fallback() -> void:
	var accent: Material
	for mi in get_parent().find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			if mesh.surface_get_material(i).resource_name.contains("accent"):
				accent = mesh.surface_get_material(i)
	var his := _grey(0.55)
	var hers := _grey(0.75)
	# his forearm and hand, lying along the bed
	_limb(Vector3(0.22, TOP, -0.42), Vector3(0.24, TOP, -0.05), 0.045, his)
	_limb(Vector3(0.24, TOP, -0.05), Vector3(0.24, TOP, 0.06), 0.052, his)
	for i in 4:
		var x := 0.205 + 0.024 * i
		_limb(Vector3(x, TOP, 0.07), Vector3(x, TOP - 0.01, 0.16), 0.012, his)
	_limb(Vector3(0.20, TOP, -0.01), Vector3(0.15, TOP - 0.01, 0.07), 0.014, his)
	_limb(Vector3(0.222, TOP, -0.10), Vector3(0.228, TOP, -0.06), 0.052, accent)
	# the hand holding his, from the bedside: palm over the back of his, fingers wrapped round
	_limb(Vector3(0.62, TOP + 0.14, 0.16), Vector3(0.33, TOP + 0.07, 0.03), 0.034, hers)
	_limb(Vector3(0.33, TOP + 0.066, 0.025), Vector3(0.24, TOP + 0.062, 0.02), 0.036, hers)
	for i in 4:
		var z := -0.022 + 0.026 * i
		_limb(Vector3(0.26, TOP + 0.064, z), Vector3(0.175, TOP + 0.04, z), 0.012, hers)
		_limb(Vector3(0.175, TOP + 0.04, z), Vector3(0.17, TOP - 0.02, z), 0.011, hers)
	_limb(Vector3(0.32, TOP + 0.05, 0.05), Vector3(0.27, TOP, 0.085), 0.014, hers)

func _grey(v: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(v, v, v)
	m.roughness = 0.9
	return m

func _limb(a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var cap := CapsuleMesh.new()
	cap.radius = r
	cap.height = a.distance_to(b) + r * 2.0
	cap.radial_segments = 8
	cap.rings = 3
	var mi := MeshInstance3D.new()
	mi.mesh = cap
	mi.material_override = mat
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	add_child(mi)
