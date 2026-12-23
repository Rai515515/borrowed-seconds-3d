extends PlayerState
var run_t: float = 0.0

func enter(_args: Dictionary = {}) -> void:
	run_t = Player.SPRINT_AFTER_S if player.carry_sprint else 0.0
	player.carry_sprint = false
	player.air_jumps_left = 1

func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	if not player.is_on_floor():
		player.left_ground_at = player.clock
		player.note_takeoff()
		player.change_state(&"fall")
		return
	if player.handle_common_actions():
		return
	var wm := player.world_move()
	if wm == Vector3.ZERO:
		player.change_state(&"idle")
		return
	var lock := player.to_lock()
	if lock.length() > 0.1:
		run_t = 0.0
		player.turn_toward(lock, delta)
		player.ground_accel(delta, wm * Player.STRAFE_SPEED)
		var along := wm.normalized().dot(lock.normalized())
		if absf(along) > 0.6:
			player.visual.play(&"Jog_Fwd", 1.0 if along > 0.0 else -0.8)
		else:
			player.visual.play(&"Walk", 1.8)
		return
	run_t += delta
	var sprint := run_t >= Player.SPRINT_AFTER_S
	var speed := Player.SPRINT_SPEED if sprint else Player.RUN_SPEED
	player.visual.play(&"Sprint" if sprint else &"Jog_Fwd")
	player.ground_accel(delta, wm * speed)
	player.turn_toward(wm, delta)
