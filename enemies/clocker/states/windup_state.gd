extends EnemyState
## The TELEGRAPH: stand still, screen + claw edges glow brighter and redder for move.startup_s. Nothing can hurt the
## player until this time is over (the hitbox only goes live in the strike state).
var move: MoveData
var locked: bool = false

func enter(args: Dictionary = {}) -> void:
	super.enter()
	move = args["move"]
	locked = false
	enemy.attacks_started += 1
	enemy.hitbox.set_active(false)
	var hit := move.anim_hit_s if move.anim_hit_s >= 0.0 else enemy.hit_frame_s
	enemy.visual.play(move.animation, clampf(hit / move.startup_s, 0.3, 2.0), 0.1)
	# TODO(sound): short rising "charge" sound when a CC0 sfx exists in the repo
	enemy.windup_started.emit(move)

func exit() -> void:
	enemy.visual.set_telegraph(0.0)
	enemy.visual.set_glow(Color(0, 0, 0, 0))

func physics_update(dt: float) -> void:
	t += dt
	enemy.friction(40.0)
	var k := clampf(t / move.startup_s, 0.0, 1.0)
	enemy.visual.set_telegraph(k)
	enemy.visual.set_glow(Color(1.0, 0.1, 0.05, 0.28 * k))
	# aim at the player until the last 0.2 s, then commit (so a sidestep dodges it)
	if t < move.startup_s - 0.2:
		enemy.face(enemy.flat_to_player(), 12.0)
	if t >= move.startup_s:
		enemy.change_state(&"strike", {"move": move})
