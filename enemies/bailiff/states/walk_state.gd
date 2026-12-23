extends EnemyState
## The Bailiff never circles: he plods at you behind the shield and picks bash or slam in range.
var ask_in: float = 0.3

func enter(_args: Dictionary = {}) -> void:
	super.enter()
	enemy.visual.set_telegraph(0.0)
	enemy.visual.set_glow(Color(0, 0, 0, 0))
	if (enemy as Bailiff).guard <= 0.0:
		(enemy as Bailiff).guard = Bailiff.GUARD_MAX

func physics_update(dt: float) -> void:
	t += dt
	var p := enemy.get_player()
	if p == null or p.state_name == &"dead":
		enemy.friction(30.0)
		enemy.visual.play(&"Idle")
		return
	var to := enemy.flat_to_player()
	var dist := to.length()
	enemy.face(to)
	var want := Vector3.ZERO
	if dist > 2.0:
		want = (enemy.steer(p.global_position) + enemy.separation() * 0.5).normalized() * enemy.data.walk_speed * (1.7 if dist > 6.0 else 1.0)   # marches across, plods up close
		enemy.visual.play(&"Walk_Formal", 1.5 if dist > 6.0 else 1.0)
	else:
		enemy.visual.play(&"Idle")
	var h := Vector3(enemy.velocity.x, 0, enemy.velocity.z).move_toward(want, 20.0 * dt)
	enemy.velocity.x = h.x
	enemy.velocity.z = h.z
	ask_in -= dt
	if ask_in > 0.0 or enemy.attack_cooldown > 0.0 or enemy.warp_left > 0.0 or dist > 3.2:
		return
	ask_in = 0.3
	var d := enemy.director()
	if d != null and not d.request_token(enemy):
		return
	var slam: bool = dist > 2.3 or randf() < 0.4
	if slam and (d == null or d.request_slam(enemy)):
		enemy.change_state(&"windup", {"move": enemy.data.lunge})
	elif dist <= enemy.data.swipe_range:
		enemy.change_state(&"windup", {"move": enemy.data.swipe})
	else:
		enemy.release_token()
