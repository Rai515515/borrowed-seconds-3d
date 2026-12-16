extends PlayerState

func enter(args: Dictionary = {}) -> void:
	if not args.get("keep_velocity", false):
		player.velocity.y = Player.JUMP_VELOCITY
	player.visual.play(&"U2_NinjaJump_Start", 2.2)

func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	var wm := player.world_move()
	player.ground_accel(delta, wm * 6.0, Player.AIR_ACCEL)
	if wm != Vector3.ZERO:
		player.turn_toward(wm, delta, 12.0)
	if player.handle_common_actions():
		return
	if player.velocity.y <= 0.0:
		player.change_state(&"fall")
