class_name HurtboxComponent
extends Area3D
## Receives hits and forwards to HealthComponent. TODO: M1.
signal hurt(damage: float, source: Node)
