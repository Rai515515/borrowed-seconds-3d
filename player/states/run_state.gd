extends PlayerState
var run_t: float = 0.0

func enter(_args: Dictionary = {}) -> void:
	run_t = 0.0
	player.air_jumps_left = 1

func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	if not player.is_on_floor():
		player.change_state(&"fall")
		return
	if player.handle_common_actions():
		return
	var wm := player.world_move()
	if wm == Vector3.ZERO:
		player.change_state(&"idle")
		return
	run_t += delta
	var sprint := run_t >= Player.SPRINT_AFTER_S
	var speed := Player.SPRINT_SPEED if sprint else Player.RUN_SPEED
	player.visual.play(&"Sprint" if sprint else &"Jog_Fwd")
	player.ground_accel(delta, wm * speed)
	player.turn_toward(wm, delta)
