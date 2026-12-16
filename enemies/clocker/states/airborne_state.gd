extends EnemyState
## Launched / juggled. Gravity x0.35 for 0.6 s after each air hit is handled by the Clocker. Lands -> knockdown.
func enter(_args: Dictionary = {}) -> void:
	super.enter()
	enemy.visual.set_telegraph(0.0)
	enemy.visual.hold_pose(&"U2_Hit_Knockback", 0.35)

func physics_update(dt: float) -> void:
	t += dt
	enemy.friction(6.0)
	if enemy.is_on_floor() and t > 0.05 and enemy.velocity.y <= 0.0:
		enemy.velocity.x = 0.0
		enemy.velocity.z = 0.0
		enemy.change_state(&"knockdown")
