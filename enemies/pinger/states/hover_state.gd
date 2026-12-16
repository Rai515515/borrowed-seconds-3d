extends EnemyState
## Strafe at 8-12 m, keep off walls, ask for the ranged token.
var flip_in: float = 2.0
var ask_in: float = 1.0

func enter(_args: Dictionary = {}) -> void:
	super.enter()
	ask_in = randf_range(0.6, 1.4)
	enemy.visual.set_telegraph(0.0)

func physics_update(dt: float) -> void:
	t += dt
	var p := enemy.get_player()
	if p == null or p.state_name == &"dead":
		enemy.friction(10.0)
		return
	var to := enemy.flat_to_player()
	var dist := to.length()
	enemy.face(to)
	flip_in -= dt
	if flip_in <= 0.0:
		enemy.circle_dir = -enemy.circle_dir
		flip_in = randf_range(1.5, 3.0)
	var want := to.normalized().cross(Vector3.UP) * enemy.circle_dir
	if dist < enemy.data.circle_min:
		want = -to.normalized() + want * 0.5
	elif dist > enemy.data.circle_max:
		want = to.normalized() + want * 0.3
	want = enemy._sidestep_walls(want.normalized()) if want.length() > 0.01 else Vector3.ZERO
	var h := Vector3(enemy.velocity.x, 0, enemy.velocity.z).move_toward(want * enemy.data.walk_speed, 8.0 * dt)
	enemy.velocity.x = h.x
	enemy.velocity.z = h.z
	ask_in -= dt
	if ask_in <= 0.0 and enemy.attack_cooldown <= 0.0 and enemy.warp_left <= 0.0 and dist <= enemy.data.token_range:
		ask_in = 0.4
		var d := enemy.director()
		if get_tree().get_nodes_in_group("orbs").size() < Orb.cap and (d == null or d.request_ranged(enemy)):
			enemy.change_state(&"windup", {"move": enemy.data.swipe})
