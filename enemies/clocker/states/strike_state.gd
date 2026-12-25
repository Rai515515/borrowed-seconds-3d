extends EnemyState
## Hitbox live for move.active_s; the lunge dashes forward (lunge_speed). Then recover.
var move: MoveData

func enter(args: Dictionary = {}) -> void:
	super.enter()
	move = args["move"]
	var kind := "shot" if move.shots > 0 else ("slam" if move.radius > 0.0 and enemy.data.behaviour != 2 else "swing_heavy")
	Sfx.play(enemy.get_tree().current_scene, kind, enemy.global_position, -3.0)
	if move.shots > 0:
		var root := enemy.get_tree().current_scene
		for i in move.shots:
			var d := enemy.facing().rotated(Vector3.UP, (i - (move.shots - 1) * 0.5) * move.shot_spread)
			var o := Orb.spawn(root, enemy.global_position + Vector3(0, 1.05, 0) + d * 0.7, d, move, enemy)
			o.speed = move.shot_speed
			o.homing = 0.0
			o.set_model(move.shot_model)
	elif move.radius > 0.0:
		enemy.area_hit(move, enemy.global_position, move.radius)
		HitSpark.spawn(enemy.get_tree().current_scene, enemy.global_position + Vector3(0, 0.4, 0), enemy.data.telegraph_color, 2.0)
	else:
		enemy.hitbox.begin_swing(enemy.make_info(move))
		enemy.hitbox.set_active(true)
	enemy.strike_started.emit(move)

func exit() -> void:
	enemy.hitbox.set_active(false)

func physics_update(dt: float) -> void:
	t += dt
	if move.lunge_speed > 0.0:
		var f := enemy.facing()
		enemy.velocity.x = f.x * move.lunge_speed
		enemy.velocity.z = f.z * move.lunge_speed
	else:
		enemy.friction(40.0)
	if move.radius > 0.0 and enemy.data.behaviour == 2:
		enemy.pivot.rotate_y(TAU * dt / maxf(move.active_s, 0.05))
	enemy.visual.set_telegraph(maxf(1.0 - t / move.active_s, 0.0) * 0.6)
	if t >= move.active_s:
		if move.chain != null:
			enemy.change_state(&"windup", {"move": move.chain})
		else:
			enemy.change_state(&"recover", {"move": move})
