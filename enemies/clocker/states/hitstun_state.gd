extends EnemyState
var dur: float = 0.4

func enter(args: Dictionary = {}) -> void:
	super.enter()
	dur = enemy.data.hitstun_s * (1.3 if args.get("long", false) else 1.0)
	enemy.visual.set_telegraph(0.0)
	enemy.visual.set_glow(Color(0, 0, 0, 0))
	enemy.visual.play_fit(&"Hit_Chest" if randf() < 0.6 else &"Hit_Head", dur)

func physics_update(dt: float) -> void:
	t += dt
	enemy.friction(22.0)
	if t >= dur:
		enemy.attack_cooldown = 0.5
		enemy.change_state(&"circle" if enemy.is_on_floor() else &"airborne")
