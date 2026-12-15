extends Node3D
## Phase 0 kill-test arena: 30x30 floor, 40 MultiMesh boxes, 1 player + up to 16 enemy mannequins, hit bursts.
const RIG := preload("res://assets/third_party/quaternius_ual/ual1.glb")
const MAX_ENEMIES := 16
var enemies: Array[Node3D] = []
var radii: Array[float] = []
var t: float = 0.0
var burst: GPUParticles3D
var burst_t: float = 0.0

func _ready() -> void:
	# floor
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30)
	fl.mesh = pm; var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.2, 0.2, 0.28); pm.material = fm
	add_child(fl)
	# 40 box props via MultiMesh
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new(); bm.size = Vector3(1, 1, 1); var bmat := StandardMaterial3D.new(); bmat.albedo_color = Color(0.8, 0.2, 0.6); bm.material = bmat
	mm.mesh = bm; mm.instance_count = 40
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	for i in 40:
		var h := rng.randf_range(0.5, 2.0)
		var p := Vector3(rng.randf_range(-14, 14), h * 0.5, rng.randf_range(-14, 14))
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1, h, 1)), p))
	var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; add_child(mmi)
	# light (no shadows) + ambient
	var sun := DirectionalLight3D.new(); sun.shadow_enabled = false; sun.rotation_degrees = Vector3(-55, 30, 0); add_child(sun)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.03, 0.03, 0.08)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.5, 0.5, 0.7); env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	# camera (third person)
	var cam := Camera3D.new(); cam.position = Vector3(0, 6, 9); add_child(cam); cam.look_at(Vector3(0, 1, 0))
	# player + enemies
	var player := _make_rig("Sword_Attack"); add_child(player)
	for i in MAX_ENEMIES:
		var e := _make_rig("Jog_Fwd" if i % 2 == 0 else "Sword_Attack"); add_child(e)
		enemies.append(e); radii.append(2.5 + 0.6 * (i % 6) + 0.3 * (i / 6))
	# hit burst: 40 particles
	burst = GPUParticles3D.new(); burst.amount = 40; burst.lifetime = 0.5; burst.one_shot = true; burst.explosiveness = 1.0
	var ppm := ParticleProcessMaterial.new(); ppm.direction = Vector3.UP; ppm.spread = 180.0; ppm.initial_velocity_min = 2.0; ppm.initial_velocity_max = 4.0
	burst.process_material = ppm
	var sm := SphereMesh.new(); sm.radius = 0.05; sm.height = 0.1; sm.radial_segments = 6; sm.rings = 3
	var smat := StandardMaterial3D.new(); smat.albedo_color = Color(0.2, 1, 1); smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.material = smat
	burst.draw_pass_1 = sm; burst.position = Vector3(0, 1, 0); add_child(burst)
	set_enemy_count(0)

func _make_rig(anim: String) -> Node3D:
	var r: Node3D = RIG.instantiate()
	var ap: AnimationPlayer = r.get_node("AnimationPlayer")
	ap.get_animation(anim).loop_mode = Animation.LOOP_LINEAR
	ap.play(anim)
	return r

func set_enemy_count(n: int) -> void:
	for i in MAX_ENEMIES:
		enemies[i].visible = i < n
		enemies[i].process_mode = Node.PROCESS_MODE_INHERIT if i < n else Node.PROCESS_MODE_DISABLED

func _process(delta: float) -> void:
	t += delta
	for i in MAX_ENEMIES:
		if not enemies[i].visible:
			continue
		var a := t * (0.6 + 0.05 * i) + i * 0.8
		var pos := Vector3(cos(a), 0, sin(a)) * radii[i]
		enemies[i].position = pos
		enemies[i].look_at(pos + Vector3(-sin(a), 0, cos(a)), Vector3.UP, true)
	burst_t += delta
	if burst_t >= 0.5:
		burst_t = 0.0
		burst.restart()
