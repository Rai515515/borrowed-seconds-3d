class_name HitInfo
extends RefCounted
## What one swing delivers to one target (world-space).
var damage: float = 0.0
var knockback: Vector3 = Vector3.ZERO
var launch_height: float = 0.0
var hitstop_s: float = 0.05
var style_points: int = 0
var move_id: StringName = &""
var source: Node3D
var heavy: bool = false
## Tick pistol: keeps an airborne target floating (resets its juggle timer) and never staggers a grounded one.
var keep_airborne: bool = false
var no_flinch: bool = false
