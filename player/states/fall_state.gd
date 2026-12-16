extends PlayerState

func enter(_args: Dictionary = {}) -> void:
	player.visual.play(&"U2_NinjaJump_Idle")

func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	var wm := player.world_move()
	player.ground_accel(delta, wm * 6.0, Player.AIR_ACCEL)
	if wm != Vector3.ZERO:
		player.turn_toward(wm, delta, 12.0)
	if player.is_on_floor():
		if player.world_move() == Vector3.ZERO:
			player.change_state(&"idle", {"land": true})
		else:
			player.change_state(&"run")
		return
	player.handle_common_actions()
