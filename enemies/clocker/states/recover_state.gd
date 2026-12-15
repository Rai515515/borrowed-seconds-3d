extends EnemyState
## Open for a counter. The token goes back to the director, then circle again.
var move: MoveData

func enter(args: Dictionary = {}) -> void:
	super.enter()
	move = args["move"]
	enemy.release_token()
	enemy.attack_cooldown = randf_range(0.8, 1.6)
	enemy.visual.set_telegraph(0.0)

func physics_update(dt: float) -> void:
	t += dt
	enemy.friction(35.0)
	if t >= move.recovery_s:
		enemy.change_state(&"circle")
