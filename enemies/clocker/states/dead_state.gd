extends EnemyState
## Death: fall animation, a small chip burst (<= 40 particles, cyan/magenta), then removed.
func enter(_args: Dictionary = {}) -> void:
	super.enter()
	enemy.visual.set_telegraph(0.0)
	enemy.visual.set_glow(Color(0, 0, 0, 0))
	enemy.visual.play_fit(&"Death01", 1.0)
	_burst()
	Sfx.play(enemy.get_tree().current_scene, "kill", enemy.global_position)

func physics_update(dt: float) -> void:
	t += dt
	enemy.friction(12.0)
	if t >= 1.1:
		enemy.queue_free()

func _burst() -> void:
	var root := enemy.get_tree().current_scene
	if root == null:
		return
	for col in [Color(0.1, 0.95, 1.0), Color(1.0, 0.15, 0.7)]:
		var p := GPUParticles3D.new()
		p.amount = 18
		p.lifetime = 0.7
		p.one_shot = true
		p.explosiveness = 1.0
		var m := ParticleProcessMaterial.new()
		m.direction = Vector3.UP
		m.spread = 70.0
		m.initial_velocity_min = 3.0
		m.initial_velocity_max = 7.0
		m.gravity = Vector3(0, -12, 0)
		p.process_material = m
		var bm := BoxMesh.new()
		bm.size = Vector3(0.09, 0.09, 0.03)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 2.5
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.material = mat
		p.draw_pass_1 = bm
		root.add_child(p)
		p.global_position = enemy.global_position + Vector3(0, 1.0, 0)
		p.emitting = true
		enemy.get_tree().create_timer(1.2).timeout.connect(p.queue_free)
