class_name HealthComponent
extends Node
signal changed(current: float, maximum: float)
signal died
@export var max_health: float = 100.0
var current: float = 100.0

func _ready() -> void:
	current = max_health

func damage(amount: float) -> void:
	if current <= 0.0:
		return
	current = maxf(current - amount, 0.0)
	changed.emit(current, max_health)
	if current <= 0.0:
		died.emit()

func heal_full() -> void:
	current = max_health
	changed.emit(current, max_health)

func is_dead() -> bool:
	return current <= 0.0
