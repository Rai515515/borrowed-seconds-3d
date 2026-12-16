extends PlayerState
## 0.25 s invulnerable. A hit landing in the first 0.15 s is a perfect dodge (see Player.receive_hit).
const DURATION := 0.45
const SPEED := 12.0
var t: float = 0.0
var dir: Vector3 = Vector3.ZERO
var perfect_done: bool = false

func enter(_args: Dictionary = {}) -> void:
	t = 0.0
	perfect_done = false
	player.last_move = null
	var wm := player.world_move()
	dir = wm.normalized() if wm != Vector3.ZERO else -player.facing
	player.snap_face(dir)
	player.visual.play_fit(&"Roll" if player.is_on_floor() else &"U2_Slide_Start", DURATION)
	if not player.is_on_floor():
		player.air_dodged = true
		player.velocity.y = maxf(player.velocity.y, 0.0) * 0.2

func physics_update(delta: float) -> void:
	t += delta
	var sp := SPEED if t < 0.3 else 0.0
	player.velocity.x = dir.x * sp
	player.velocity.z = dir.z * sp
	player.apply_gravity(delta, 1.0 if player.is_on_floor() else 0.3)
	if t >= 0.3:
		if player.handle_common_actions():
			return
	if t >= DURATION:
		player.idle_or_run()
