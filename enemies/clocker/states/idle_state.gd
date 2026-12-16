extends EnemyState
## Standing still (warp-in pause, or no player around). Hands over to circle when ready.
func enter(_args: Dictionary = {}) -> void:
	super.enter()
	enemy.visual.play(&"U2_Zombie_Idle")
	enemy.visual.set_telegraph(0.0)
	enemy.visual.set_glow(Color(0, 0, 0, 0))

func physics_update(dt: float) -> void:
	t += dt
	enemy.friction(30.0)
	if enemy.warp_left > 0.0 or enemy.get_player() == null:
		return
	enemy.change_state(&"circle")
