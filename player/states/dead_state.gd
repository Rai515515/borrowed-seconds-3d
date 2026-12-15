extends PlayerState
## TODO(M1c): the pause menu / mission controller may take over; for now auto-respawn after 2 s.
var t: float = 0.0

func enter(_args: Dictionary = {}) -> void:
	t = 0.0
	player.velocity = Vector3(0, player.velocity.y, 0)
	player.visual.play_fit(&"Death01", 1.4)

func physics_update(delta: float) -> void:
	t += delta
	player.apply_gravity(delta)
	player.ground_accel(delta, Vector3.ZERO, 30.0)
	if t >= 2.0:
		player.respawn()
