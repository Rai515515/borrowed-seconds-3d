extends EnemyState
## The TELEGRAPH: stand still, screen + claw edges glow brighter and redder for move.startup_s. Nothing can hurt the
## player until this time is over (the hitbox only goes live in the strike state).
var move: MoveData
var locked: bool = false

func enter(args: Dictionary = {}) -> void:
	super.enter()
	move = args["move"]
	locked = false
	enemy.attacks_started += 1
	enemy.hitbox.set_active(false)
	var hit := move.anim_hit_s if move.anim_hit_s >= 0.0 else enemy.hit_frame_s
	enemy.visual.play(move.animation, clampf(hit / move.startup_s, 0.3, 2.0), 0.1)
	if move.radius > 0.0:
		FloorMark.circle(enemy.get_tree().current_scene, enemy.global_position, move.radius, enemy.data.telegraph_color, move.startup_s)
	if move.shots > 0:
		for i in move.shots:
			FloorMark.line(enemy.get_tree().current_scene, enemy.global_position, enemy.flat_to_player().rotated(Vector3.UP, (i - (move.shots - 1) * 0.5) * move.shot_spread), 16.0, 0.35, enemy.data.telegraph_color, move.startup_s)
	elif move.lunge_speed > 0.0 and enemy.data.behaviour in [3, 8]:
		FloorMark.line(enemy.get_tree().current_scene, enemy.global_position, enemy.flat_to_player(), move.lunge_speed * move.active_s + 1.5, 1.1, enemy.data.telegraph_color, move.startup_s)
		locked = true
	Sfx.play(enemy.get_tree().current_scene, "tele_heavy" if move.radius > 0.0 else "tele", enemy.global_position)
	if locked or move.shots > 0:
		enemy.face(enemy.flat_to_player(), 9999.0)   # the line on the floor is a promise: he does not turn any more
	enemy.windup_started.emit(move)

func exit() -> void:
	enemy.visual.set_telegraph(0.0)
	enemy.visual.set_glow(Color(0, 0, 0, 0))

func physics_update(dt: float) -> void:
	t += dt
	enemy.friction(40.0)
	var k := clampf(t / move.startup_s, 0.0, 1.0)
	enemy.visual.set_telegraph(k)
	var gc := enemy.data.telegraph_color
	enemy.visual.set_glow(Color(gc.r, gc.g, gc.b, 0.28 * k))
	if move.radius > 0.0 and enemy.data.behaviour == 2:
		enemy.pivot.rotate_y(14.0 * k * dt)   # winding up like a spring
	# aim at the player until the last 0.2 s, then commit (so a sidestep dodges it)
	if not locked and move.shots == 0 and t < move.startup_s - 0.2 and not (move.radius > 0.0 and enemy.data.behaviour == 2):
		enemy.face(enemy.flat_to_player(), 12.0)
	if t >= move.startup_s:
		enemy.change_state(&"strike", {"move": move})
