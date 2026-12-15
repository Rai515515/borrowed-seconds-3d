extends PlayerState
## TODO(M1c): replace the auto-respawn with the pause-menu restart.
var t: float = 0.0

func enter(_args: Dictionary = {}) -> void:
	t = 0.0
	player.velocity = Vector3(0, player.velocity.y, 0)
	player.visual.play_fit(&"Death01", 1.4)

func physics_update(delta: float) -> void:
	t += delta
	player.apply_gravity(delta)
	player.ground_accel(delta, Vector3.ZERO, 30.0)
	if t >= 3.0:
		player.respawn()
