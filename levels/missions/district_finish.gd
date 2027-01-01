extends RefCounted
## Recessed clockwork inlays. One batch per court, no physics or navigation changes.
static func apply(world: Node, zones: Array, district: String) -> void:
	var env_node := world.get_node_or_null("WorldEnvironment") as WorldEnvironment
	var brass := Color("c19963")
	var lamp := Color("4de1dd")
	var haze := Color("283859")
	match district:
		"tide":
			brass = Color("829ba7")
			lamp = Color("f4a044")
			haze = Color("234957")
		"row":
			brass = Color("c68a48")
			lamp = Color("ffe3a4")
			haze = Color("54394a")
		"tower":
			brass = Color("b9adb0")
			lamp = Color("ff4760")
			haze = Color("442136")
	if env_node != null and env_node.environment != null:
		var env := env_node.environment.duplicate() as Environment
		env.fog_light_color = haze
		env.fog_density = 0.0075
		env.ambient_light_color = Color("75829b").lerp(haze, 0.17)
		env.adjustment_contrast = 1.075
		env_node.environment = env
	for area: Area3D in zones:
		var shape := (area.get_child(0) as CollisionShape3D).shape as BoxShape3D
		var centre := area.global_position
		var ray := PhysicsRayQueryParameters3D.create(centre + Vector3.UP * 0.4, centre + Vector3.DOWN * 12.0, CombatConsts.L_WORLD)
		var hit := area.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty() or (hit.normal as Vector3).y < 0.98:
			continue
		var radius := clampf(minf(shape.size.x, shape.size.z) * 0.37, 1.5, 6.5)
		var transforms: Array[Transform3D] = []
		var colors: Array[Color] = []
		for i in 60:
			var angle := TAU * float(i) / 60.0
			var axes := Basis(Vector3.UP, angle)
			var big := i % 5 == 0
			for strip in 2:
				var length := radius * (0.11 if big else 0.042)
				var scale_v := Vector3(0.09 if big else 0.038, 0.008, length)
				var offset := radius - length * 0.5
				if strip == 1:
					scale_v = Vector3(radius * 0.101, 0.008, 0.032)
					offset = radius + 0.12
				transforms.append(Transform3D(axes * Basis.from_scale(scale_v), axes.z * offset))
				colors.append(lamp if big and strip == 0 else brass.darkened(0.28 if strip == 0 else 0.46))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var tile := BoxMesh.new()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.metallic = 0.35
		mat.roughness = 0.33
		tile.material = mat
		mm.mesh = tile
		mm.instance_count = transforms.size()
		for i in transforms.size():
			mm.set_instance_transform(i, transforms[i])
			mm.set_instance_color(i, colors[i])
		var dial := MultiMeshInstance3D.new()
		dial.multimesh = mm
		dial.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dial.visibility_range_end = 38.0
		world.add_child(dial)
		dial.global_position = (hit.position as Vector3) + Vector3.UP * 0.015

