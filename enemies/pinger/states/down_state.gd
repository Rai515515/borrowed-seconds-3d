extends EnemyState
## Shot down: falls, lies there 2 s (juggle it), then takes off again.
func enter(_args: Dictionary = {}) -> void:
	super.enter()
	enemy.velocity.x = 0.0
	enemy.velocity.z = 0.0

func physics_update(dt: float) -> void:
	enemy.friction(5.0)
	enemy.visual.rotation.z = move_toward(enemy.visual.rotation.z, 0.5, 4.0 * dt)
	if enemy.is_on_floor():
		t += dt
	if t >= Pinger.DOWN_S:
		enemy.attack_cooldown = 1.0
		enemy.change_state(&"circle")

func exit() -> void:
	enemy.visual.rotation.z = 0.0
