extends Node
## Camera instability, not camera movement: how fast the view turns on its own while locked on, and that a steady run,
## dodge-speed reversals and a locked target passing overhead do not make the view whip round or shake.
## Run: godot --headless --fixed-fps 60 res://tests/sim/sim_camera_stability.tscn
const MAX_TURN_DEG := 4.0          # per 1/60 s frame (240 deg/s)
var fails := 0
var rig: CameraRig
var body: CharacterBody3D
var foe: Node3D

func check(ok: bool, msg: String) -> void:
	print("  ok   " if ok else "  FAIL ", msg)
	if not ok:
		fails += 1

## Run `frames` frames; returns [largest yaw step in degrees, times the turn direction flipped].
func watch(frames: int, move: Callable = Callable()) -> Array:
	var worst := 0.0
	var flips := 0
	var dir := 0.0
	var last := rig.yaw
	for i in frames:
		if move.is_valid():
			move.call(i)
		await get_tree().process_frame
		var step := angle_difference(last, rig.yaw)
		last = rig.yaw
		worst = maxf(worst, absf(rad_to_deg(step)))
		if absf(step) > 0.005:
			if dir != 0.0 and signf(step) != dir:
				flips += 1
			dir = signf(step)
	return [worst, flips]

## How far (degrees) the view is from looking at the locked target.
func off_target() -> float:
	var to := foe.global_position - body.global_position
	return absf(rad_to_deg(angle_difference(rig.yaw, atan2(-to.x, -to.z))))

func _ready() -> void:
	body = CharacterBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 0
	add_child(body)
	foe = Node3D.new()
	add_child(foe)
	rig = (load("res://camera/camera_rig.tscn") as PackedScene).instantiate()
	rig.target = body
	add_child(rig)
	for i in 10:
		await get_tree().process_frame
	foe.global_position = Vector3(0, 0, -6)
	rig.lock_target = foe
	await watch(60)
	check(off_target() < 2.0, "locked on a target ahead: view on it (%.1f deg off)" % off_target())
	# switch to / boss leaps behind the player
	foe.global_position = Vector3(0.3, 0, 6)
	var r: Array = await watch(150)
	check(r[0] <= MAX_TURN_DEG, "target appears behind: no whip (largest turn %.1f deg in a frame)" % r[0])
	check(off_target() < 5.0, "... and the view still gets there within 2.5 s (%.1f deg off)" % off_target())
	# target walks straight through the player
	r = await watch(120, func(i: int) -> void: foe.global_position = Vector3(0.6, 0, 6.0 - i * 0.1))
	check(r[0] <= MAX_TURN_DEG, "target passes the player: no whip (largest turn %.1f deg in a frame)" % r[0])
	# dodge-speed direction reversals with the target ahead
	foe.global_position = Vector3(0, 0, -6)
	await watch(150)
	r = await watch(120, func(i: int) -> void:
		body.velocity = Vector3(12.0 if (i / 12) % 2 == 0 else -12.0, 0, 0)
		body.global_position.x += body.velocity.x / 60.0)
	check(r[0] <= MAX_TURN_DEG, "rapid side dodges: no whip (largest turn %.1f deg in a frame)" % r[0])
	check(r[1] <= 12, "rapid side dodges: turns only with the dodges, no shake (%d direction flips in 10 reversals)" % r[1])
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
