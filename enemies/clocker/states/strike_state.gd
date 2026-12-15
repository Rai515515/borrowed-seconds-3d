extends EnemyState
## Hitbox live for move.active_s; the lunge dashes forward (lunge_speed). Then recover.
var move: MoveData

func enter(args: Dictionary = {}) -> void:
	super.enter()
	move = args["move"]
	var i := HitInfo.new()
	i.damage = move.damage
	i.knockback = enemy.pivot.global_basis * move.knockback
	i.hitstop_s = move.hitstop_s
	i.move_id = move.id
	i.source = enemy
	enemy.hitbox.begin_swing(i)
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
	enemy.visual.set_telegraph(maxf(1.0 - t / move.active_s, 0.0) * 0.6)
	if t >= move.active_s:
		enemy.change_state(&"recover", {"move": move})
