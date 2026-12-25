extends PlayerState
## 0.25 s invulnerable. A hit landing in the first 0.15 s is a perfect dodge (see Player.receive_hit).
## Fast burst, then it blends into a sprint if the stick is held (or settles if not): it never stops dead.
## From the third dodge in a row the safe time shrinks and the next one has to wait: spamming is not a shield.
const DURATION := 0.45
const SPEED := 12.0
const BURST_S := 0.24
const NEXT_AT := 0.3
var t: float = 0.0
var dir: Vector3 = Vector3.ZERO
var perfect_done: bool = false

func enter(_args: Dictionary = {}) -> void:
	t = 0.0
	Sfx.play(player, "dodge")
	perfect_done = false
	player.dodge_chain = player.dodge_chain + 1 if player.clock - player.dodge_end < Player.CHAIN_DODGE_S else 1
	player.last_move = null
	var wm := player.world_move()
	dir = wm.normalized() if wm != Vector3.ZERO else -player.facing
	player.snap_face(dir)
	player.visual.play_fit(&"Roll" if player.is_on_floor() else &"U2_Slide_Start", DURATION)
	if not player.is_on_floor():
		player.air_dodged = true
		player.velocity.y = maxf(player.velocity.y, 0.0) * 0.2

func exit() -> void:
	player.dodge_end = player.clock

func physics_update(delta: float) -> void:
	t += delta
	var wm := player.world_move()
	var going := wm != Vector3.ZERO
	var sp := SPEED
	if t > BURST_S:
		var k := (t - BURST_S) / (DURATION - BURST_S)
		sp = lerpf(SPEED, Player.SPRINT_SPEED if going else 0.0, clampf(k, 0.0, 1.0))
		if going:   # steer the tail of the roll
			dir = dir.slerp(wm.normalized(), 1.0 - exp(-10.0 * delta)).normalized() if dir.dot(wm.normalized()) > -0.95 else wm.normalized()
			player.turn_toward(dir, delta, 14.0)
	player.velocity.x = dir.x * sp
	player.velocity.z = dir.z * sp
	player.apply_gravity(delta, 1.0 if player.is_on_floor() else 0.3)
	if t >= (NEXT_AT if player.dodge_chain < 3 else DURATION):
		if player.handle_common_actions():
			return
	if t >= DURATION:
		player.carry_sprint = going
		player.note_takeoff()
		player.idle_or_run()
