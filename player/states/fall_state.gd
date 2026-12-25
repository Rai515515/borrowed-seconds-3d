extends PlayerState

func enter(_args: Dictionary = {}) -> void:
	player.visual.play(&"U2_NinjaJump_Idle")

func physics_update(delta: float) -> void:
	player.air_move(delta)
	if player.is_on_floor():
		Sfx.play(player, "land")
		if player.world_move() == Vector3.ZERO:
			player.change_state(&"idle", {"land": true})
		else:
			player.carry_sprint = player.air_speed > Player.RUN_SPEED + 0.5
			player.change_state(&"run")
		return
	player.handle_common_actions()
