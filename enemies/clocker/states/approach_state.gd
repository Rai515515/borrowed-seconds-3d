extends EnemyState
## Has an attack token: jog at the player (nav path), then start a swipe (close) or a lunge (mid range).
var want_lunge: bool = false

func enter(_args: Dictionary = {}) -> void:
	super.enter()
	want_lunge = enemy.data.lunge != null and randf() < enemy.data.lunge_chance
	enemy.visual.play(&"Jog_Fwd")

func physics_update(dt: float) -> void:
	t += dt
	var p := enemy.get_player()
	if p == null or p.state_name == &"dead":
		enemy.release_token()
		enemy.change_state(&"circle")
		return
	var data := enemy.data
	var to := enemy.flat_to_player()
	var dist := to.length()
	enemy.face(to)
	if data.behaviour == 7 and data.swipe != null:
		enemy.change_state(&"windup", {"move": data.swipe})   # the skipper steps through time (Skipper)
		return
	if data.behaviour == 4 and dist > data.swipe_range:
		if enemy.can_see_player():
			enemy.change_state(&"windup", {"move": data.lunge})
			return
	if dist <= data.swipe_range and data.swipe != null:
		enemy.change_state(&"windup", {"move": data.swipe})
		return
	if want_lunge and data.behaviour != 4 and dist >= data.lunge_min and dist <= data.lunge_max:
		enemy.change_state(&"windup", {"move": data.lunge})
		return
	if t > 5.0:
		enemy.release_token()
		enemy.attack_cooldown = 1.0
		enemy.change_state(&"circle")
		return
	var want := enemy.steer(p.global_position) + enemy.separation() * 0.5
	if data.behaviour == 1 and dist > 3.0:
		want = want.normalized().rotated(Vector3.UP, 0.8 * signf(sin(t * 6.0)))   # zig-zag
	want = want.normalized() * data.jog_speed if want.length() > 0.01 else Vector3.ZERO
	var h := Vector3(enemy.velocity.x, 0, enemy.velocity.z).move_toward(want, 40.0 * dt)
	enemy.velocity.x = h.x
	enemy.velocity.z = h.z
