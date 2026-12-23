extends EnemyState
## No attack token: keep 4-6 m from the player, strafe around them, face them. Asks the director for a token.
var flip_in: float = 3.0
var ask_in: float = 0.0
var _probe_t: float = 0.0
var _probe_pos := Vector3.ZERO

func enter(_args: Dictionary = {}) -> void:
	super.enter()
	flip_in = randf_range(1.5, 3.5)
	ask_in = randf_range(0.2, 0.8)
	enemy.visual.set_telegraph(0.0)
	enemy.visual.set_glow(Color(0, 0, 0, 0))

func physics_update(dt: float) -> void:
	t += dt
	var p := enemy.get_player()
	if p == null or p.state_name == &"dead":
		enemy.friction(30.0)
		enemy.visual.play(&"U2_Zombie_Idle")
		return
	var to := enemy.flat_to_player()
	var dist := to.length()
	var data := enemy.data
	enemy.face(to)
	flip_in -= dt
	if flip_in <= 0.0:
		enemy.circle_dir = -enemy.circle_dir
		flip_in = randf_range(1.5, 3.5)
	var want := Vector3.ZERO
	var speed := data.walk_speed
	if data.behaviour == 1 and dist > data.circle_min:
		# rusher: never circles, zig-zags straight in
		want = enemy.steer(p.global_position).rotated(Vector3.UP, 0.8 * signf(sin(enemy.clock * 6.0)))
		speed = data.jog_speed
		enemy.visual.play(&"Jog_Fwd")
	elif dist > data.circle_max:
		want = enemy.steer(p.global_position)
		speed = data.jog_speed
		enemy.visual.play(&"Jog_Fwd")
	elif dist < data.circle_min:
		want = -to.normalized()
		enemy.visual.play(&"U2_Zombie_Walk_Fwd")
	else:
		var tangent := to.normalized().cross(Vector3.UP) * enemy.circle_dir
		want = enemy._sidestep_walls(tangent)
		enemy.visual.play(&"U2_Zombie_Walk_Fwd")
	want += enemy.separation() * 0.8
	if want.length() > 0.01:
		want = want.normalized() * speed
	var h := Vector3(enemy.velocity.x, 0, enemy.velocity.z).move_toward(want, 25.0 * dt)
	enemy.velocity.x = h.x
	enemy.velocity.z = h.z
	# stuck against something: after 2 s without progress, go the other way
	_probe_t += dt
	if _probe_t >= 2.0:
		if enemy.global_position.distance_to(_probe_pos) < 0.4 and want.length() > 0.1:
			enemy.circle_dir = -enemy.circle_dir
			flip_in = 3.0
		_probe_t = 0.0
		_probe_pos = enemy.global_position
	# token request
	ask_in -= dt
	if ask_in <= 0.0 and enemy.attack_cooldown <= 0.0 and enemy.warp_left <= 0.0 and dist <= data.token_range:
		ask_in = 0.35
		var d := enemy.director()
		if d == null or (d.request_ranged(enemy) if data.ranged else d.request_token(enemy)):
			enemy.change_state(&"approach")
