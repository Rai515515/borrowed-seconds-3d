class_name EnemyData
extends Resource
## Per-enemy numbers as data (docs/TECH_SPEC.md "Data-driven"). Attacks are MoveData:
## startup_s = the TELEGRAPH (wind-up) time, active_s = hitbox on, recovery_s = vulnerable after.
@export var id: StringName = &"clocker"
@export var max_hp: float = 100.0
@export var walk_speed: float = 2.2      # circling
@export var jog_speed: float = 4.6       # approaching
@export var circle_min: float = 4.0
@export var circle_max: float = 6.0
@export var token_range: float = 6.5     # asks for an attack token inside this distance
@export var swipe_range: float = 2.4     # distance at which it starts a swipe
@export var lunge_min: float = 3.0       # lunge is used from this distance..
@export var lunge_max: float = 6.0       # ..to this one
@export var swipe: MoveData
@export var lunge: MoveData
@export var hitstun_s: float = 0.4
@export var launch_mult: float = 1.2     # >1 = launches easily
@export var getup_s: float = 0.6
@export var knockdown_s: float = 0.9
@export var turn_rate: float = 9.0
