extends PlayerState

func enter(_args: Dictionary = {}) -> void:
	player.visual.play(&"Jump")

func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	var wm := player.world_move()
	player.ground_accel(delta, wm * 6.0, Player.AIR_ACCEL)
	if wm != Vector3.ZERO:
		player.turn_toward(wm, delta, 12.0)
	if player.is_on_floor():
		player.idle_or_run()
		return
	player.handle_common_actions()
