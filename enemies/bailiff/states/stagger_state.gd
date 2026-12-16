extends EnemyState
## Guard broken: wide open for 2.5 s, launchable. The shield comes back afterwards.
const DURATION := 2.5

func enter(_args: Dictionary = {}) -> void:
	super.enter()
	enemy.visual.set_telegraph(0.0)
	enemy.visual.set_glow(Color(0, 0, 0, 0))
	enemy.visual.play_fit(&"U2_Idle_Shield_Break", 1.0)

func physics_update(dt: float) -> void:
	t += dt
	enemy.friction(20.0)
	if t >= DURATION:
		(enemy as Bailiff).guard = Bailiff.GUARD_MAX
		enemy.change_state(&"circle")
