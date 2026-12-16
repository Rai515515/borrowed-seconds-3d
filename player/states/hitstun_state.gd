extends PlayerState
var t: float = 0.0
var dur: float = 0.35

func enter(args: Dictionary = {}) -> void:
	var info: HitInfo = args["info"]
	t = 0.0
	dur = 0.5 if info.heavy else 0.35
	player.last_move = null
	player.visual.play_fit(&"U2_Hit_Knockback" if info.heavy else &"Hit_Chest", dur)

func physics_update(delta: float) -> void:
	t += delta
	player.ground_accel(delta, Vector3.ZERO, 14.0)
	player.apply_gravity(delta)
	if t >= dur:
		player.idle_or_run()
