extends SceneTree
## One-off (already run): bakes the night look recipe (tools/perf/look_v2_recipe.gd) into mission_01.tscn
## as real nodes/resources. godot --headless --path . --script tools/bake_look.gd
func _init() -> void:
	var path := "res://levels/missions/mission_01.tscn"
	var recipe: GDScript = load("res://tools/perf/look_v2_recipe.gd")
	var scene := (load(path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	if scene.has_node("NightLook"):
		print("already baked")
		quit()
		return
	var e := (scene.get_node("WorldEnvironment") as WorldEnvironment).environment
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.03, 0.03, 0.09)
	sm.sky_horizon_color = Color(0.32, 0.10, 0.30)
	sm.ground_horizon_color = Color(0.12, 0.05, 0.14)
	sm.ground_bottom_color = Color(0.01, 0.01, 0.02)
	sky.sky_material = sm
	e.sky = sky
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 1.0
	e.ambient_light_sky_contribution = 0.5
	e.ambient_light_color = Color(0.36, 0.32, 0.58)
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.35
	e.glow_enabled = true
	e.glow_intensity = 0.75
	e.glow_hdr_threshold = 1.05
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	for i in 7:
		e.set_glow_level(i, 1.0 if i in [1, 2, 3] else 0.0)
	e.fog_enabled = true
	e.fog_light_color = Color(0.24, 0.11, 0.32)
	e.fog_density = 0.014
	e.fog_sky_affect = 0.6
	e.fog_height = 2.5
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.12
	e.adjustment_saturation = 1.2
	var moon := scene.get_node("Moon") as DirectionalLight3D
	moon.light_energy = 0.35
	moon.light_color = Color(0.55, 0.6, 1.0)
	var look := Node3D.new()
	look.name = "NightLook"
	scene.add_child(look)
	look.owner = scene
	var n := 0
	for p in recipe.PROBES:
		var rp := ReflectionProbe.new()
		rp.name = "Probe%d" % n
		rp.size = p[1]
		rp.box_projection = true
		rp.update_mode = ReflectionProbe.UPDATE_ONCE
		rp.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		rp.position = p[0]
		look.add_child(rp)
		rp.owner = scene
		n += 1
	n = 0
	for l in recipe.EXTRA_LIGHTS:
		var o := OmniLight3D.new()
		o.name = "Neon%d" % n
		o.light_color = l[1]
		o.light_energy = l[2]
		o.omni_range = l[3]
		o.omni_attenuation = 1.4
		o.position = l[0]
		look.add_child(o)
		o.owner = scene
		n += 1
	# rain: two camera-attached sheets
	var rig := scene.get_node("CameraRig")
	scene.set_editable_instance(rig, true)
	var cam := rig.get_node("Arm/Camera")
	var mat: ShaderMaterial = recipe.rain_material()
	n = 0
	for d in [3.0, 7.0]:
		var q := MeshInstance3D.new()
		q.name = "Rain%d" % n
		var qm := QuadMesh.new()
		qm.size = Vector2(d * 2.2, d * 1.4)
		q.mesh = qm
		q.material_override = mat
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.position = Vector3(0, 0, -d)
		q.rotation_degrees = Vector3(0, 0, 8)
		cam.add_child(q)
		q.owner = scene
		n += 1
	var ps := PackedScene.new()
	print("pack ", ps.pack(scene), " save ", ResourceSaver.save(ps, path))
	scene.free()
	quit()
