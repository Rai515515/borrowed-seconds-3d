extends PlayerState
## Plays one MoveData: startup -> active (hitbox on) -> recovery. Cancels: next hit, dodge, jump.
var move: MoveData
var t: float = 0.0
var active_on: bool = false
var active_over: bool = false
var followed: bool = false
var _flurry_t: float = 0.0
var sounded: bool = false
var winding: bool = false
const BIG: Array[StringName] = [&"heavy", &"launcher", &"stinger", &"helm_breaker", &"second_hand", &"round_trip", &"gaunt_heavy", &"clock_break", &"gaunt_shock"]

func enter(args: Dictionary = {}) -> void:
	move = args["move"]
	sounded = false
	winding = false
	t = 0.0
	active_on = false
	active_over = false
	followed = false
	_flurry_t = 0.0
	player.current_move_id = move.id
	player.last_move = null
	player.face_for_attack()
	player.hitbox.begin_swing(player.make_info(move))
	if move.anim_hit_s >= 0.0:
		player.visual.play_move(move.animation, move.anim_hit_s, move.startup_s, move.anim_speed, move.anim_rec)
	else:
		player.visual.play_fit(move.animation, move.total_s())
	if not player.is_on_floor():
		if move.dive_speed > 0.0:
			player.velocity = Vector3.ZERO
		elif move.air_gravity_scale < 1.0:
			player.velocity.y = maxf(player.velocity.y * 0.3, 1.0)
			player.velocity.x *= 0.3
			player.velocity.z *= 0.3

func exit() -> void:
	player.visual.tempo = 1.0
	player.hitbox.set_active(false)
	if player.visual.trail != null:
		player.visual.trail.emit_now(false)
	player.last_move = move
	player.last_move_t = t
	player.last_move_end_clock = player.clock

func physics_update(delta: float) -> void:
	delta *= player.attack_speed
	t += delta
	player.visual.tempo = player.attack_speed
	if not sounded and t >= move.startup_s - 0.09:       # the air is loudest just before the blow
		sounded = true
		Sfx.play(player, "swing_heavy" if BIG.has(move.id) else ("swing_fist" if String(move.id).begins_with("gaunt") else "swing"))
	var airborne := not player.is_on_floor()
	var in_active := t >= move.startup_s and t < move.active_end_s() and not active_over
	if in_active != active_on:
		active_on = in_active
		if move.radius > 0.0:
			if in_active:
				player.area_attack(move)
				if Player.BREAK_MOVES.has(move.id):
					# Low-intensity clock ripple; never a full-screen flash.
					FloorMark.sector(player.get_tree().current_scene, player.global_position, move.radius - 0.18, move.radius, 0.0, TAU, Color(0.3, 0.8, 0.86), 0.25)
					Sfx.play(player, "slam", Vector3.INF, -7.0)
		elif move.id != &"overtime":
			player.hitbox.set_active(in_active)
	if in_active and move.radius <= 0.0 and move.id != &"overtime":
		player.cleave_attack(move)
	if move.radius > 0.0 and not Player.BREAK_MOVES.has(move.id):
		player.pivot.rotate_y(TAU * delta / (move.active_end_s() + 0.1) if t < move.active_end_s() else 0.0)
	if move.id == &"overtime" and in_active:
		_flurry_t -= delta
		if _flurry_t <= 0.0:
			_flurry_t = 0.18
			player.overtime_hit()
	if player.visual.trail != null:
		player.visual.trail.emit_now(t > move.startup_s - 0.06 and t < move.active_end_s() + 0.02 and not active_over)
	_move_body(delta, airborne, in_active)
	# launcher: hold Attack to jump up with the enemy
	if move.follow_jump_speed > 0.0 and not followed and t >= move.active_end_s():
		followed = true
		# the LAUNCH button only follows an enemy that really went up
		if (player.input.held(&"attack") or (player.special_held and player.juggle_target != null)) and player.is_on_floor():
			player.followed_once = true
			player.velocity.y = move.follow_jump_speed
			player.change_state(&"jump", {"keep_velocity": true})
			return
	if t >= move.active_end_s():
		player.try_fire() # Tick can follow any swing once its active window is over
	_heavy_windup()
	var cancelable_dodge := active_over or move.can_dodge_cancel_at(t)
	if cancelable_dodge and player.buffer.has(&"dodge", player.clock) and player.can_dodge():
		player.buffer.consume(&"dodge", player.clock)
		player.change_state(&"dodge")
		return
	if player.buffer.has(&"attack", player.clock):
		var next := player.plan_attack(move, t)
		if next != null:
			player.start_attack(next)
			return
	if cancelable_dodge and player.buffer.has(&"jump", player.clock):
		if player.is_on_floor():
			player.buffer.consume(&"jump", player.clock)
			player.change_state(&"jump")
			return
		if player.air_jumps_left > 0:
			player.buffer.consume(&"jump", player.clock)
			player.air_jumps_left -= 1
			player.change_state(&"jump")
			return
	# the blow is over and the stick is held: run on instead of standing out the recovery (the string can still go on)
	if not airborne and move.dive_speed <= 0.0 and t >= move.active_end_s() + 0.12 and player.world_move() != Vector3.ZERO \
			and not player.input.held(&"attack") and not player.modifier_active():
		player.idle_or_run()
		return
	if t >= move.total_s():
		player.idle_or_run()

## While Attack stays down after the first swing, hold the Heavy's own opening frame so the charge can be seen.
## Pose only: timing, damage and cancels are unchanged.
func _heavy_windup() -> void:
	if move.id != &"ground_1" and move.id != &"gaunt_1":
		return
	var holding := player.input.held(&"attack") and player.is_on_floor() and not player._heavy_used
	if not winding and holding and t >= move.active_end_s() + 0.03:
		winding = true
		var next: MoveData = player.moves[&"gaunt_heavy" if move.id == &"gaunt_1" else &"heavy"]
		player.visual.hold_pose(next.animation, maxf(next.anim_hit_s - next.startup_s * next.anim_speed, 0.0))
	elif winding and not holding and not player._heavy_used:
		winding = false
		player.visual.play(move.anim_rec if move.anim_rec != &"" else &"Sword_Idle", 1.0, 0.1)

func _move_body(delta: float, airborne: bool, in_active: bool) -> void:
	if move.dive_speed > 0.0:
		# helm breaker: hover through startup, dive until we land, then recover
		if t < move.startup_s:
			player.velocity = Vector3.ZERO
		elif not active_over:
			player.velocity = Vector3(0, -move.dive_speed, 0)
			if player.is_on_floor() and t > move.startup_s + 0.04:
				active_over = true
				player.hitbox.set_active(false)
				active_on = false
				t = maxf(t, move.active_end_s())
				Sfx.play(player, "slam", Vector3.INF, -4.0)
				Events.camera_shake_requested.emit(0.22, 0.25)
		else:
			player.ground_accel(delta, Vector3.ZERO, 60.0)
			player.apply_gravity(delta)
		return
	if not airborne and t < move.startup_s and _glide():
		pass
	elif move.lunge_speed > 0.0 and in_active:
		player.velocity.x = player.facing.x * move.lunge_speed
		player.velocity.z = player.facing.z * move.lunge_speed
	else:
		player.ground_accel(delta, Vector3.ZERO, 40.0 if not airborne else 6.0)
	player.apply_gravity(delta, move.air_gravity_scale if airborne else 1.0)
	if airborne and move.air_gravity_scale < 1.0:
		_track_target(delta)

## Ground hits close a small gap to the target during the wind-up, so a swing that looks in range is in range.
func _glide() -> bool:
	if move.radius > 0.0 or move.id == &"overtime":
		return false
	var tgt := player.attack_target()
	if tgt == null or absf(tgt.global_position.y - player.global_position.y) > 1.2:
		return false
	var to := tgt.global_position - player.global_position
	to.y = 0
	var d := to.length()
	if d <= Player.GLIDE_FROM or d > Player.GLIDE_TO:
		return false
	var v := to.normalized() * minf((d - Player.GLIDE_FROM + 0.1) / maxf(move.startup_s - t, 0.02), Player.GLIDE_SPEED)
	player.velocity.x = v.x
	player.velocity.z = v.z
	return true

## Air strings drift toward the enemy being juggled (height + a little sideways) so the chain connects.
func _track_target(delta: float) -> void:
	var tgt := player.attack_target()
	if tgt == null:
		return
	var to := tgt.global_position - player.global_position
	var want_vy := clampf((to.y - 0.2) * 5.0, -3.0, 9.0)
	player.velocity.y = move_toward(player.velocity.y, want_vy, 70.0 * delta)
	var flat := Vector3(to.x, 0, to.z)
	if flat.length() > 1.2:
		var v := flat.normalized() * 4.0
		player.velocity.x = move_toward(player.velocity.x, v.x, 30.0 * delta)
		player.velocity.z = move_toward(player.velocity.z, v.z, 30.0 * delta)
