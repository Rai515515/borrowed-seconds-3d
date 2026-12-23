class_name MoveData
extends Resource
## One attack, as data (docs/TECH_SPEC.md "MoveData"). knockback is in attacker-local space: -Z = forward.
@export var id: StringName = &""
@export var animation: StringName = &"Sword_Attack"
## Second inside the clip where the blow visibly lands; the clip is started so it lands as startup ends. <0 = stretch.
@export var anim_hit_s: float = -1.0
@export var anim_speed: float = 1.0
## Recovery clip queued when `animation` ends.
@export var anim_rec: StringName = &""
@export var damage: float = 10.0
@export var startup_s: float = 0.1
@export var active_s: float = 0.1
@export var recovery_s: float = 0.3
@export var cancel_from_s: float = 0.2
@export var cancels_into: Array[StringName] = []
@export var hitstop_s: float = 0.05
@export var knockback: Vector3 = Vector3.ZERO
@export var launch_height: float = 0.0
@export var style_points: int = 10
@export var input_pattern: String = ""
## Enemy attacks: > 0 = hits everything within this radius (no hit box); shows a floor ring while winding up.
@export var radius: float = 0.0
## Enemy attacks: next hit of a flurry (wound up again after this one instead of recovering).
@export var chain: MoveData
@export_group("Draft 4: shots")
## Enemy attacks: > 0 = fires this many straight shots instead of a blow; the floor shows their path while winding up.
@export var shots: int = 0
@export var shot_speed: float = 16.0
@export var shot_spread: float = 0.22
@export var shot_model: String = "clock_hand"
@export_group("M1a extras (see DECISIONS D-03)")
## Forward speed (m/s) while the move is active (stinger dash).
@export var lunge_speed: float = 0.0
## Downward speed (m/s) from the end of startup until landing (helm breaker).
@export var dive_speed: float = 0.0
## Gravity multiplier while this move plays in the air.
@export var air_gravity_scale: float = 1.0
## If > 0 and Attack is still held when active ends, the player jumps at this speed (launcher follow).
@export var follow_jump_speed: float = 0.0

func total_s() -> float:
	return startup_s + active_s + recovery_s

func active_end_s() -> float:
	return startup_s + active_s

func phase_at(t: float) -> StringName:
	if t < startup_s:
		return &"startup"
	if t < active_end_s():
		return &"active"
	if t < total_s():
		return &"recovery"
	return &"done"

## True if the move may be cancelled into `into` at time t (chain continuation).
func can_cancel_at(t: float, into: StringName) -> bool:
	return cancels_into.has(into) and t >= cancel_from_s and t <= total_s() + CombatConsts.CHAIN_GRACE_S

## Dodge may cancel any move once its active window is over.
func can_dodge_cancel_at(t: float) -> bool:
	return t >= active_end_s()

func is_heavy_hit() -> bool:
	return hitstop_s >= 0.09
