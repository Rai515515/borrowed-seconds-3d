class_name HealthComponent
extends Node
signal changed(current: float, maximum: float)
signal died
@export var max_health: float = 100.0
var current: float = max_health
func damage(amount: float) -> void:
	current = maxf(current - amount, 0.0)
	changed.emit(current, max_health)
	if current <= 0.0:
		died.emit()
