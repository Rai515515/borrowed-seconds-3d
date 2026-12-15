class_name HitboxComponent
extends Area3D
## Enabled only during a move's active window. TODO: M1.
signal hit(target: Node)
@export var damage: float = 10.0
