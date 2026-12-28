extends Node
## Seconds / Overclock / Debt. world_scale is read by enemies+projectiles (never Engine.time_scale).
## Hits earn Seconds; Overclock burns them; with none left it runs into Debt (up to the Credit Line).
## Earned Seconds repay Debt first. Pure rules (unit-tested without the engine).
signal world_scale_changed(scale: float)
signal collector_noticed
const OVERCLOCK_SCALE := 0.5
const DRAIN_PER_S := 1.0
const PURPLE_AT := 5.0
const GLITCH_MULT := 1.3
const GLITCH_HEIGHT := 2.5
var glitch_center := Vector3.ZERO
var glitch_radius := 0.0
var world_scale: float = 1.0:
	set(v):
		world_scale = v
		world_scale_changed.emit(v)
var max_seconds: float = 10.0
var credit_line: float = 10.0
var seconds: float = 10.0
var debt: float = 0.0
var borrowed: float = 0.0       # everything he chose to take past zero in this run (paying back does not undo it)
var overclock: bool = false
var drain_mult: float = 1.0     # the Regent's freeze circles double the drain
var no_drain: bool = false      # "Grace Period" pickup
var noticed: bool = false       # the Collector has noticed this debt
var _slow_left: float = 0.0
var _slow_scale: float = 1.0

func reset_run(reserve: float = 10.0, credit: float = 10.0) -> void:
	max_seconds = reserve
	credit_line = credit
	seconds = reserve
	debt = 0.0
	borrowed = 0.0
	noticed = false
	overclock = false
	no_drain = false
	drain_mult = 1.0
	_slow_left = 0.0
	clear_glitch_zone()
	_apply()
	_changed()

func earn(amount: float) -> void:
	var pay := minf(debt, amount)
	debt -= pay
	seconds = minf(seconds + amount - pay, max_seconds)
	_rearm_collector()
	_changed()

func can_spend(amount: float) -> bool:
	return seconds + maxf(credit_line - debt, 0.0) >= amount

## Take from the bar first, then borrow. Never past the Credit Line. Returns what was actually taken.
func spend(amount: float) -> float:
	var from_bar := minf(seconds, amount)
	seconds -= from_bar
	var past_zero := minf(amount - from_bar, maxf(credit_line - debt, 0.0))
	debt += past_zero
	borrowed += past_zero
	_check_cap()
	_changed()
	return from_bar + past_zero

## The Collector's hits: take Seconds; with none left it becomes Debt.
func steal(amount: float) -> void:
	var from_bar := minf(seconds, amount)
	seconds -= from_bar
	debt = minf(debt + amount - from_bar, credit_line)
	_check_cap()
	_changed()

func set_overclock(on: bool) -> void:
	on = on and (no_drain or can_spend(0.05))
	if on == overclock:
		return
	overclock = on
	_apply()

func slow_mo(scale: float, duration: float) -> void:
	_slow_scale = scale
	_slow_left = duration
	_apply()

## Perfect dodge: a Second of Debt is forgiven.
func refund_debt(amount: float) -> void:
	debt = maxf(debt - amount, 0.0)
	_rearm_collector()
	_changed()

func tick(delta: float) -> void:
	if _slow_left > 0.0:
		_slow_left -= delta
		if _slow_left <= 0.0:
			_apply()
	if overclock and not no_drain:
		spend(DRAIN_PER_S * drain_mult * delta)
		if not can_spend(0.001):
			set_overclock(false)

func _process(delta: float) -> void:
	tick(delta)

func _apply() -> void:
	var s := OVERCLOCK_SCALE if overclock else 1.0
	if _slow_left > 0.0:
		s = minf(s, _slow_scale)
	world_scale = s

## Local arena glitch affects enemies only. Overclock still slows the rest of the world.
func set_glitch_zone(center: Vector3, radius: float) -> void:
	glitch_center = center
	glitch_radius = maxf(radius, 0.0)

func clear_glitch_zone() -> void:
	glitch_radius = 0.0

func enemy_scale_at(at: Vector3) -> float:
	if debt < PURPLE_AT or glitch_radius <= 0.0:
		return world_scale
	var d := at - glitch_center
	if absf(d.y) <= GLITCH_HEIGHT and Vector2(d.x, d.z).length_squared() <= glitch_radius * glitch_radius:
		return world_scale * GLITCH_MULT
	return world_scale

func _rearm_collector() -> void:
	if debt < credit_line * 0.5:
		noticed = false

func _check_cap() -> void:
	if not noticed and debt >= credit_line - 0.001:
		noticed = true
		collector_noticed.emit()

func _changed() -> void:
	var ev := get_node_or_null("/root/Events") if is_inside_tree() else null
	if ev != null:
		ev.seconds_changed.emit(seconds, debt)
