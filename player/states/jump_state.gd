extends PlayerState

func enter(args: Dictionary = {}) -> void:
	player.note_takeoff()
	Sfx.play(player, "jump")
	if not args.get("keep_velocity", false):
		player.velocity.y = Player.JUMP_VELOCITY
	player.visual.play(&"U2_NinjaJump_Start", 2.2)

func physics_update(delta: float) -> void:
	player.air_move(delta)
	if player.handle_common_actions():
		return
	if player.velocity.y <= 0.0:
		player.change_state(&"fall")
