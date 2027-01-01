class_name CameraRig
extends Node3D
## Third-person camera v2 (Draft 2, Claude Duet reference implementation, measured with the playtest bot).
## - Close, over-the-shoulder framing; look-ahead; auto-recentre behind the player after 1.5 s without camera input.
## - Lock-on frames player + target (bias toward the player), distance grows with separation.
## - Occlusion: the SpringArm only collides with WALLS (layer CAMERA_BLOCK); props never pull the camera in.
##   Level geometry close to the lens dithers away (near fade, set up by setup_level_fade()).
## Orbit: right stick / arrow keys / mouse (click the window to capture, Esc to release).
const CAMERA_BLOCK := 32          # physics layer bit 6: walls, gates, floors (see setup_level_layers)
## Shop signs and posters: they always have a wall behind them, so they can fade out sooner without showing a hole.
const SIGN_MATERIALS := ["dr_signs_atlas", "dr_vsigns_atlas", "dr_print_atlas", "dr_glow_pal", "env_glow"]
const SIGN_FADE_NEAR := 1.6
const SIGN_FADE_FAR := 3.0
const OVERHEAD := 64              # physics layer bit 7: awnings and other cover above head height (camera rays only)
const OVERHEAD_Y := 2.2           # a face this far above the level origin, lying mostly flat, can hide the player from above
const PIVOT_RADIUS := 0.25        # same as the arm's sphere
const TOUCH_WIDEN := 6.0          # a phone is held close and thumbs hide the lower corners (D04)
@export var target: Node3D
@export var base_distance: float = 4.2
@export var pivot_height: float = 1.55
@export var shoulder_offset: float = 0.3
@export var default_pitch: float = 0.22
@export var orbit_speed: float = 2.6
@export var mouse_sens: float = 0.003
@export var invert_y: bool = false
@export var follow_rate: float = 9.0
@export var look_ahead_s: float = 0.25
@export var recentre_after_s: float = 1.5
@export var recentre_rate: float = 2.2
@export var lock_yaw_rate: float = 4.0
@export var lock_yaw_max: float = 4.0        # rad/s: a target switch or a boss leaping behind must swing, not whip
@export var crowd_distance: float = 4.7
@export var frame_juggle: bool = true     # S10: lead toward a launched enemy (never turns the view by itself)
var yaw: float = 0.0
var pitch: float = 0.22
var lock_target: Node3D
var _shake_amp: float = 0.0
var _shake_left: float = 0.0
var _shake_dur: float = 0.001
var _idle_input_t: float = 0.0
var _fov_kick: float = 0.0
var _lift: float = 0.0   # extra downward tilt to see over crates and stalls
var _combat_pullback := 0.0
var _base_fov: float = 65.0
var _pivot_shape: SphereShape3D
@onready var arm: SpringArm3D = $Arm
@onready var cam: Camera3D = $Arm/Camera

func _ready() -> void:
	add_to_group("camera_rig")
	Events.camera_shake_requested.connect(shake)
	top_level = true
	pitch = default_pitch
	arm.collision_mask = CAMERA_BLOCK
	arm.margin = 0.15
	_pivot_shape = SphereShape3D.new()
	_pivot_shape.radius = PIVOT_RADIUS
	cam.fov = _base_fov
	if target != null:
		global_position = target.global_position + Vector3(0, pivot_height, 0)

## Walls/floors/gates get the CAMERA_BLOCK bit; bodies named props_* (stalls, barriers, crates...) do not.
## Call once after the level is in the tree (MissionController does).
static func setup_level_layers(level: Node) -> void:
	for b in level.find_children("*", "StaticBody3D", true, false):
		var sb := b as StaticBody3D
		if String(sb.name).begins_with("props_"):
			sb.collision_layer = CombatConsts.L_WORLD
		else:
			sb.collision_layer = CombatConsts.L_WORLD | CAMERA_BLOCK

## Awnings and ledges have no collision, so the arm passes through them and the camera ends up looking at
## their tops. Copy the flat, high faces onto a ray-only layer: nothing bumps into it, _lift_needed reads it.
static func setup_overhead(level: Node3D) -> void:
	for mi in level.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or String(m.name).contains("sky") or not String(m.name).begins_with("zone_"):
			continue
		var to_level := level.global_transform.affine_inverse() * m.global_transform
		var faces := m.mesh.get_faces()
		var high := PackedVector3Array()
		for i in range(0, faces.size(), 3):
			var a := to_level * faces[i]
			var b := to_level * faces[i + 1]
			var c := to_level * faces[i + 2]
			var n := (b - a).cross(c - a)
			if minf(a.y, minf(b.y, c.y)) >= OVERHEAD_Y and absf(n.y) > 0.5 * n.length():
				high.append_array([faces[i], faces[i + 1], faces[i + 2]])
		if high.is_empty():
			continue
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(high)
		var body := StaticBody3D.new()
		body.name = "overhead"
		body.collision_layer = OVERHEAD
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		m.add_child(body)

## Near fade: level surfaces within near..far metres of the lens dither out, so a wall or awning the
## camera brushes never fills the screen. Floors are left alone (they would show holes at the bottom edge).
static func setup_level_fade(level: Node, near: float = 0.8, far: float = 2.2) -> void:
	# The same material resources also appear in title/cinematics or as other mesh instances.
	# Opt in THIS level, once, without changing another scene's window/ground shading.
	preload("res://levels/hub/market_materials.gd").grade_signs(level as Node3D)
	var fade_variants: Dictionary = {} # Local to this room: never pin a previous mission's textures.
	var skip := ["env_asphalt", "env_paving", "env_sidewalk", "env_wet", "dr_grime"]
	for mi in level.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i) as StandardMaterial3D
			if mat == null or skip.has(mat.resource_name) or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			var is_sign := SIGN_MATERIALS.has(mat.resource_name)
			var span := Vector2(SIGN_FADE_NEAR if is_sign else near, SIGN_FADE_FAR if is_sign else far)
			if not fade_variants.has(mat):
				fade_variants[mat] = {}
			var variants: Dictionary = fade_variants[mat]
			if not variants.has(span):
				var copy := mat.duplicate() as StandardMaterial3D
				copy.resource_name = mat.resource_name
				copy.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
				copy.distance_fade_min_distance = span.x
				copy.distance_fade_max_distance = span.y
				variants[span] = copy
			m.set_surface_override_material(i, variants[span])

## Smallest change of tilt from which the player's chest is visible: up to see over low props, down to see
## under an awning. Walls are the SpringArm's job; hits close to the lens dither away, so they don't count.
func _lift_needed() -> float:
	var space := get_world_3d().direct_space_state
	var chest := target.global_position + Vector3(0, 1.2, 0)
	var best := 0.0
	var best_score := -1
	for extra in [0.0, 0.2, -0.15, 0.4, -0.3, 0.6, -0.45]:
		var tilt := clampf(pitch + extra, -0.1, 1.15)
		var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -tilt)
		var eye := global_position + b * Vector3(shoulder_offset, 0, arm.spring_length)
		var score := _sight_score(space, eye, chest, b.x)
		if score > best_score:   # ties keep the smaller change
			best_score = score
			best = tilt - pitch
		if score == 4:
			break
	return best

## 0..4: the chest counts double and each shoulder once, so half a player behind an awning edge still counts.
func _sight_score(space: PhysicsDirectSpaceState3D, eye: Vector3, chest: Vector3, side: Vector3) -> int:
	var score := 0
	for point in [[0.0, 2], [-0.3, 1], [0.3, 1]]:
		var q := PhysicsRayQueryParameters3D.create(eye, chest + side * point[0], CombatConsts.L_WORLD | OVERHEAD)
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			var layer := (hit["collider"] as CollisionObject3D).collision_layer
			# walls are the arm's job; cover right at the lens has mostly dithered away
			var see_through := 1.0 if layer & OVERHEAD else 2.2
			if not (layer & CAMERA_BLOCK) and eye.distance_to(hit["position"]) >= see_through:
				continue
		score += point[1]
	return score

## Furthest point from `from` toward `to` that does not enter a wall. The arm starts at the pivot, so a pivot
## inside a wall (look-ahead in a dodge, shoulder offset) would put the lens in the bricks.
func _clear_of_walls(from: Vector3, to: Vector3) -> Vector3:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _pivot_shape
	q.transform = Transform3D(Basis.IDENTITY, from)
	q.motion = to - from
	q.collision_mask = CAMERA_BLOCK
	var safe := get_world_3d().direct_space_state.cast_motion(q)
	return from + (to - from) * safe[0]

func shake(strength: float, duration: float) -> void:
	_shake_amp = maxf(_shake_amp * (_shake_left / _shake_dur), strength)
	_shake_dur = maxf(duration, 0.02)
	_shake_left = _shake_dur

func fov_kick(deg: float = 4.0) -> void:
	_fov_kick = deg

## Touch drag (T1): same effect as the mouse, in radians. Resets the auto-recentre timer.
func touch_orbit(rel: Vector2) -> void:
	yaw -= rel.x
	pitch = clampf(pitch + rel.y * (-1.0 if invert_y else 1.0), -0.1, 1.0)
	_idle_input_t = 0.0

func _touch_layer() -> Node:
	if target != null and is_instance_valid(target):
		return target.get_node_or_null("TouchControls")
	return null

func _touch_active() -> bool:
	var tc := _touch_layer()
	return tc != null and bool(tc.get("touch_mode"))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		# Web touch bridges can deliver both screen and mouse motion (sometimes with
		# a physical-looking device ID). Touch owns the camera until actual
		# keyboard/gamepad input switches mode.
		if event.device == InputEvent.DEVICE_ID_EMULATION or _touch_active():
			return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * mouse_sens
		pitch = clampf(pitch + event.relative.y * mouse_sens * (-1.0 if invert_y else 1.0), -0.1, 1.0)
		_idle_input_t = 0.0
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta: float) -> void:
	if not is_instance_valid(target) or not target.is_inside_tree():
		return
	var touch_active := _touch_active()
	var tc := _touch_layer()
	var manual_touch: bool = touch_active and tc != null and tc.has_method("is_camera_dragging") and tc.is_camera_dragging()
	var o := Vector2.ZERO if touch_active else Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	if o.length() > 0.1:
		_idle_input_t = 0.0
	else:
		_idle_input_t += delta
	yaw -= o.x * orbit_speed * delta
	pitch = clampf(pitch + o.y * orbit_speed * 0.6 * delta * (-1.0 if invert_y else 1.0), -0.1, 1.0)
	var at := target.global_position
	if target.has_method("smooth_position"):
		at = target.smooth_position()
	var vel := Vector3.ZERO
	if target is CharacterBody3D:
		vel = (target as CharacterBody3D).velocity
	var flat_vel := Vector3(vel.x, 0, vel.z)
	# Keep the shoulder tracking a sprint, without projecting a dash several
	# metres beyond its endpoint or centering a remote target behind the hero.
	var focus := at + (flat_vel * look_ahead_s).limit_length(1.30)
	var dist := base_distance
	var height := pivot_height
	var locked: bool = is_instance_valid(lock_target) and lock_target.is_inside_tree() and (not lock_target.has_method("is_alive") or lock_target.is_alive())
	if locked:
		var to := lock_target.global_position - target.global_position
		var flat := Vector3(to.x, 0, to.z)
		# Mouse and controller/arrow-key orbit deserve the same grace period
		# as touch. Otherwise the target-centering correction fights manual input.
		if not manual_touch and _idle_input_t > 0.35:
			if flat.length() > 0.5:
				var step := angle_difference(yaw, atan2(-flat.x, -flat.z)) * (1.0 - exp(-lock_yaw_rate * delta))
				yaw += clampf(step, -lock_yaw_max * delta, lock_yaw_max * delta)
			pitch = lerpf(pitch, default_pitch + 0.06, 1.0 - exp(-4.0 * delta))
		# Only lead into the target as it comes into view. Never point the
		# spring arm through the player during a 180-degree lock switch.
		var ahead := Vector3(-sin(yaw), 0.0, -cos(yaw))
		var alignment := smoothstep(-0.1, 0.8, ahead.dot(flat.normalized()))
		focus = at + (flat * 0.32).limit_length(1.05) * alignment
		# Keep the player's feet clear of the lower edge. A juggle widens
		# the two-shot instead of dragging the hero out of the bottom.
		height += clampf(to.y * 0.30, -0.32, 0.62)
		dist = minf(base_distance + flat.length() * 0.19 + absf(to.y) * 0.36, 6.6)
	elif frame_juggle and target is Player and is_instance_valid((target as Player).juggle_target):
		var up := (target as Player).juggle_target.global_position - target.global_position
		var over := Vector3(up.x, 0, up.z)
		var facing_it := smoothstep(-0.1, 0.8, Vector3(-sin(yaw), 0.0, -cos(yaw)).dot(over.normalized()))
		focus = at + (over * 0.32).limit_length(0.9) * facing_it
		height += clampf(up.y * 0.30, -0.32, 0.62)
		dist = minf(base_distance + over.length() * 0.15 + absf(up.y) * 0.36, 6.0)
	# Camera-relative movement must never feed back into touch yaw (strafe/back
	# would continually change the velocity heading). Touch users own their view.
	elif not touch_active and flat_vel.length() > 1.0 and _idle_input_t > recentre_after_s:
		# Camera-relative movement feeds back into yaw on desktop as well: holding
		# A/D/S or diagonal stick while recentering would curve the run indefinitely.
		# Only deliberately running straight ahead is eligible for auto-centering.
		var recenter := true
		if target is Player:
			var stick := (target as Player).input.move()
			recenter = stick.y < -0.6 and absf(stick.x) < 0.12
		if recenter:
			yaw = lerp_angle(yaw, atan2(-flat_vel.x, -flat_vel.z), 1.0 - exp(-recentre_rate * delta))
			pitch = lerpf(pitch, default_pitch, 1.0 - exp(-2.0 * delta))
	# Phone: swing back behind him only while the stick is pushed (mostly) forward and no thumb is on the
	# camera, so strafing and backing away never drag the view round.
	elif touch_active and not manual_touch and flat_vel.length() > 1.0 and _idle_input_t > recentre_after_s and target is Player:
		var push := (target as Player).input.move()
		if push.y < -0.6 and absf(push.x) < 0.35:
			yaw = lerp_angle(yaw, atan2(-flat_vel.x, -flat_vel.z), 1.0 - exp(-recentre_rate * 0.6 * delta))
			pitch = lerpf(pitch, default_pitch, 1.0 - exp(-1.5 * delta))
	var near := 0
	for n in get_tree().get_nodes_in_group("targetable"):
		var t := n as Node3D
		if t != null and t.global_position.distance_to(target.global_position) < 8.0:
			near += 1
	if near >= 3:
		dist = maxf(dist, crowd_distance)
	var extra := clampf((dist - base_distance) * 2.0, 0.0, 4.0)
	_combat_pullback = lerpf(_combat_pullback, extra, 1.0 - exp(-5.0 * delta))
	var want := focus + Vector3(0, height, 0)
	global_position = global_position.lerp(want, 1.0 - exp(-follow_rate * delta))
	# Limit follow lag on reversals, launchers, falls and checkpoint warps.
	var lag := global_position - at
	var horizontal := Vector3(lag.x, 0.0, lag.z).limit_length(1.35)
	global_position = at + horizontal + Vector3.UP * clampf(lag.y, 0.86, 2.18)
	var over_player := Vector3(at.x, global_position.y, at.z)
	global_position = _clear_of_walls(over_player, global_position)
	rotation.y = yaw
	var side := Basis(Vector3.UP, yaw) * Vector3(shoulder_offset, 0, 0)
	arm.position = Vector3(_clear_of_walls(global_position, global_position + side).distance_to(global_position), 0, 0)
	arm.spring_length = lerpf(arm.spring_length, dist, 1.0 - exp(-6.0 * delta))
	var need := _lift_needed()
	_lift = lerpf(_lift, need, 1.0 - exp(-(7.0 if absf(need) > absf(_lift) else 1.5) * delta))
	arm.rotation.x = -minf(pitch + _lift, 1.15)
	_fov_kick = move_toward(_fov_kick, 0.0, 40.0 * delta)
	cam.fov = _base_fov + (TOUCH_WIDEN if touch_active else 0.0) + _fov_kick + _combat_pullback
	if _shake_left > 0.0:
		_shake_left = maxf(_shake_left - delta, 0.0)
		var k := minf(_shake_amp, 0.075 if touch_active else 0.12) * (_shake_left / _shake_dur)
		cam.h_offset = randf_range(-k, k)
		cam.v_offset = randf_range(-k, k)
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0
