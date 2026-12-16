extends RefCounted
## LOOK v2 recipe for mission_01 (to be moved into the scene by Claude Code): environment, reflection probes,
## extra neon lights per arena (<= 8 per zone mesh), screen-space rain sheet on the camera.
const PROBES := [  # centre, size (one per space)
	[Vector3(0, 3.5, 10), Vector3(9, 8, 9)],
	[Vector3(0, 3.5, -6), Vector3(24, 8, 24)],
	[Vector3(0, 3.5, -24), Vector3(9, 8, 12)],
	[Vector3(0, 3.5, -40), Vector3(24, 8, 20)],
	[Vector3(0, 3.5, -56), Vector3(9, 8, 12)],
	[Vector3(0, 3.5, -76), Vector3(28, 8, 28)],
]
const EXTRA_LIGHTS := [  # pos, colour, energy, range (sign / shop spill)
	[Vector3(-9.5, 2.6, -14), Color(1.0, 0.3, 0.75), 2.2, 8.0],
	[Vector3(9.5, 2.6, 0), Color(0.1, 0.85, 1.0), 2.2, 8.0],
	[Vector3(0, 5.5, -17.5), Color(0.2, 0.9, 1.0), 1.8, 9.0],
	[Vector3(-9.5, 2.6, -38), Color(1.0, 0.55, 0.2), 2.0, 8.0],
	[Vector3(8, 3.4, -46), Color(0.1, 1.0, 0.8), 2.0, 8.0],
	[Vector3(0, 6.0, -88), Color(0.1, 0.9, 1.0), 3.0, 12.0],
	[Vector3(-11, 2.6, -80), Color(1.0, 0.2, 0.6), 2.0, 8.0],
	[Vector3(11, 2.6, -70), Color(1.0, 0.6, 0.2), 2.0, 8.0],
]

func apply(root: Node) -> void:
	var we := root.get_node("WorldEnvironment") as WorldEnvironment
	var e := we.environment
	# sky only feeds ambient + reflections (background stays a dark gradient)
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.03, 0.03, 0.09)
	sm.sky_horizon_color = Color(0.32, 0.10, 0.30)
	sm.ground_horizon_color = Color(0.12, 0.05, 0.14)
	sm.ground_bottom_color = Color(0.01, 0.01, 0.02)
	sm.sky_energy_multiplier = 1.0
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
	e.glow_strength = 1.0
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.05
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	for i in 7:
		e.set_glow_level(i, 1.0 if i in [1, 2, 3] else 0.0)
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	e.fog_light_color = Color(0.24, 0.11, 0.32)
	e.fog_light_energy = 1.0
	e.fog_density = 0.014
	e.fog_sky_affect = 0.6
	e.fog_height = 2.5
	e.fog_height_density = 0.0
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.12
	e.adjustment_saturation = 1.2
	var moon := root.get_node("Moon") as DirectionalLight3D
	moon.light_energy = 0.35
	moon.light_color = Color(0.55, 0.6, 1.0)
	for p in PROBES:
		var rp := ReflectionProbe.new()
		rp.size = p[1]
		rp.box_projection = true
		rp.update_mode = ReflectionProbe.UPDATE_ONCE
		rp.intensity = 1.0
		rp.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		root.add_child(rp)
		rp.global_position = p[0]
	for l in EXTRA_LIGHTS:
		var o := OmniLight3D.new()
		o.light_color = l[1]
		o.light_energy = l[2]
		o.omni_range = l[3]
		o.omni_attenuation = 1.4
		o.shadow_enabled = false
		root.add_child(o)
		o.global_position = l[0]
	# player light: soft cool fill so the hero, nearby enemies and the wet floor read in the dark
	var pl := root.get_node("Player") as Node3D
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.6, 0.8, 1.0)
	fill.light_energy = 0.9
	fill.omni_range = 6.0
	fill.omni_attenuation = 1.2
	pl.add_child(fill)
	fill.position = Vector3(0, 2.4, 0.8)
	# rain: two big camera-attached sheets with a scrolling streak shader (no particles)
	var rig := root.get_node("CameraRig") as Node3D
	var cams: Array[Camera3D] = [root.get_node("CameraRig/Arm/Camera") as Camera3D]
	for c in cams:
		_add_rain(c)

static func rain_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform float speed = 1.6;
uniform float density = 90.0;
uniform vec4 tint : source_color = vec4(0.55, 0.75, 1.0, 1.0);
uniform float strength = 0.22;
float h(float n) { return fract(sin(n * 127.1) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	float col = floor(uv.x * density);
	float off = h(col) * 10.0;
	float sp = speed * (0.7 + 0.6 * h(col + 3.1));
	float y = fract(uv.y * 3.0 + TIME * sp + off);
	float streak = smoothstep(0.0, 0.04, y) * (1.0 - smoothstep(0.04, 0.22, y));
	float x = abs(fract(uv.x * density) - 0.5);
	streak *= 1.0 - smoothstep(0.02, 0.08, x);
	streak *= step(0.45, h(col + 7.7));
	ALBEDO = tint.rgb;
	ALPHA = 1.0;
	EMISSION = vec3(0.0);
	ALBEDO = tint.rgb * streak * strength;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m

func _add_rain(c: Camera3D) -> void:
	var mat := rain_material()
	for d in [3.0, 7.0]:
		var q := MeshInstance3D.new()
		var pm := QuadMesh.new()
		pm.size = Vector2(d * 2.2, d * 1.4)
		q.mesh = pm
		q.material_override = mat
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.add_child(q)
		q.position = Vector3(0, 0, -d)
		q.rotation_degrees = Vector3(0, 0, 8)
