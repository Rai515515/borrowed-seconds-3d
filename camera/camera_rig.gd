class_name CameraRig
extends Node3D
## Third-person camera: SpringArm3D with collision, lock-on framing, shake API.
## Orbit: right stick / arrow keys / mouse (click the window to capture, Esc to release).
@export var target: Node3D
@export var base_distance: float = 5.5
@export var pivot_height: float = 1.5
@export var orbit_speed: float = 2.6
@export var mouse_sens: float = 0.003
var yaw: float = 0.0
var pitch: float = 0.4
var lock_target: Node3D
var _shake_amp: float = 0.0
var _shake_left: float = 0.0
var _shake_dur: float = 0.001
@onready var arm: SpringArm3D = $Arm
@onready var cam: Camera3D = $Arm/Camera

func _ready() -> void:
	add_to_group("camera_rig")
	Events.camera_shake_requested.connect(shake)
	top_level = true
	if target != null:
		global_position = target.global_position + Vector3(0, pivot_height, 0)

## Small, short shake. strength ~0.05 (light) .. 0.25 (slam).
func shake(strength: float, duration: float) -> void:
	_shake_amp = maxf(_shake_amp * (_shake_left / _shake_dur), strength)
	_shake_dur = maxf(duration, 0.02)
	_shake_left = _shake_dur

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * mouse_sens
		pitch = clampf(pitch + event.relative.y * mouse_sens, -0.1, 1.2)
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE # TODO(M1c): pause menu

func _process(delta: float) -> void:
	if target == null:
		return
	var o := Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	yaw -= o.x * orbit_speed * delta
	pitch = clampf(pitch + o.y * orbit_speed * 0.6 * delta, -0.1, 1.2)
	var focus := target.global_position
	var dist := base_distance
	if lock_target != null and is_instance_valid(lock_target):
		var to := lock_target.global_position - target.global_position
		var flat := Vector3(to.x, 0, to.z)
		if flat.length() > 0.5:
			yaw = lerp_angle(yaw, atan2(-flat.x, -flat.z), 1.0 - exp(-5.0 * delta))
		pitch = lerpf(pitch, 0.32, 1.0 - exp(-4.0 * delta))
		focus = target.global_position + to * 0.5
		dist = base_distance + clampf(flat.length() * 0.5, 0.0, 4.0)
	var want := focus + Vector3(0, pivot_height, 0)
	global_position = global_position.lerp(want, 1.0 - exp(-12.0 * delta))
	rotation.y = yaw
	arm.rotation.x = -pitch
	arm.spring_length = lerpf(arm.spring_length, dist, 1.0 - exp(-6.0 * delta))
	if _shake_left > 0.0:
		_shake_left = maxf(_shake_left - delta, 0.0)
		var k := _shake_amp * (_shake_left / _shake_dur)
		cam.h_offset = randf_range(-k, k)
		cam.v_offset = randf_range(-k, k)
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0
