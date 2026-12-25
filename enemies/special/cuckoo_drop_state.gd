extends EnemyState
## Wind-up for the cuckoo's bomb: glows, then lets go.
var move: MoveData

func enter(args: Dictionary = {}) -> void:
	super.enter()
	move = args["move"]
	enemy.attacks_started += 1
	Sfx.play(enemy.get_tree().current_scene, "orb", enemy.global_position)
	enemy.windup_started.emit(move)

func exit() -> void:
	enemy.visual.set_telegraph(0.0)

func physics_update(dt: float) -> void:
	t += dt
	enemy.friction(10.0)
	enemy.visual.set_telegraph(clampf(t / move.startup_s, 0.0, 1.0))
	if t >= move.startup_s:
		(enemy as Cuckoo).bomb(move)
		enemy.attack_cooldown = randf_range(1.6, 2.4)
		enemy.release_token()
		enemy.change_state(&"circle")
