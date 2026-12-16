extends EnemyState
## Lying down (cannot be hit), then gets up. The tail of the state is the get-up animation.
var getting_up: bool = false

func enter(_args: Dictionary = {}) -> void:
	super.enter()
	getting_up = false
	enemy.visual.play_fit(&"Death01", enemy.data.knockdown_s * 1.3)

func physics_update(dt: float) -> void:
	t += dt
	enemy.friction(30.0)
	if not getting_up and t >= enemy.data.knockdown_s:
		getting_up = true
		enemy.visual.play_fit(&"U2_LayToIdle", enemy.data.getup_s)
	if t >= enemy.data.knockdown_s + enemy.data.getup_s:
		enemy.attack_cooldown = 0.6
		enemy.change_state(&"circle")
