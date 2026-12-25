extends EnemyState
## The telegraph: lens ramps for move.startup_s, then the orb(s) leave.
var move: MoveData

func enter(args: Dictionary = {}) -> void:
	super.enter()
	move = args["move"]
	enemy.attacks_started += 1
	Sfx.play(enemy.get_tree().current_scene, "orb", enemy.global_position)
	enemy.windup_started.emit(move)

func exit() -> void:
	enemy.visual.set_telegraph(0.0)
	enemy.visual.set_glow(Color(0, 0, 0, 0))

func physics_update(dt: float) -> void:
	t += dt
	enemy.friction(12.0)
	enemy.face(enemy.flat_to_player(), 10.0)
	var k := clampf(t / move.startup_s, 0.0, 1.0)
	enemy.visual.set_telegraph(k)
	enemy.visual.set_glow(Color(1.0, 0.1, 0.05, 0.3 * k))
	if t >= move.startup_s:
		_fire()
		enemy.attack_cooldown = randf_range(1.8, 2.8)
		enemy.release_token()
		enemy.change_state(&"circle")

func _fire() -> void:
	var pinger := enemy as Pinger
	var p := enemy.get_player()
	if p == null:
		return
	pinger.volleys += 1
	var from := enemy.global_position + Vector3(0, 0.95, 0) + enemy.facing() * 0.6
	var aim := (p.global_position + Vector3(0, 1.0, 0) - from).normalized()
	var spread := [0.0]
	if pinger.volleys % 3 == 0:
		spread = [0.0, 0.32, -0.32]
	for a in spread:
		if get_tree().get_nodes_in_group("orbs").size() >= Orb.cap:
			break
		Sfx.play(enemy.get_tree().current_scene, "shot", enemy.global_position, -7.0)
		Orb.spawn(enemy.get_tree().current_scene, from, aim.rotated(Vector3.UP, a), move, pinger)
		pinger.orbs_fired += 1
