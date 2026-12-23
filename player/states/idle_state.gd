extends PlayerState

func enter(args: Dictionary = {}) -> void:
	if args.get("land", false):
		player.visual.play_then(&"U2_NinjaJump_Land", 2.5, &"Idle")
	else:
		player.visual.play(&"Idle")
	player.air_jumps_left = 1

func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.ground_accel(delta, Vector3.ZERO, 60.0)
	if not player.is_on_floor():
		player.left_ground_at = player.clock
		player.note_takeoff()
		player.change_state(&"fall")
		return
	player.turn_toward(player.to_lock(), delta)
	if player.handle_common_actions():
		return
	if player.world_move() != Vector3.ZERO:
		player.change_state(&"run")
