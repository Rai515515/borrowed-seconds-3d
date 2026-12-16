extends EnemyState
## One script for all the Collector's states; the logic lives in Collector.boss_enter / boss_update.

func enter(_args: Dictionary = {}) -> void:
	super.enter()
	(enemy as Collector).boss_enter(StringName(String(name).to_lower()))

func exit() -> void:
	if name == &"Strike":
		enemy.hitbox.set_active(false)

func physics_update(dt: float) -> void:
	t += dt
	(enemy as Collector).boss_update(StringName(String(name).to_lower()), t, dt)
