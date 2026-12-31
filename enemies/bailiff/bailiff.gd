class_name Bailiff
extends Clocker
## Riot Bailiff: shield guard from the front. Heavy, Launcher, Helm Breaker or a 3-shot Tick burst break it
## (2.5 s stagger, then launchable). Hits from behind skip the guard. Attacks: shield bash, ground slam.
const GUARD_MAX := 75.0
const BREAKERS: Array[StringName] = [&"heavy", &"launcher", &"helm_breaker", &"round_trip", &"overtime", &"second_hand", &"gaunt_3", &"gaunt_heavy", &"clock_break", &"gaunt_shock"]
const TICK_GUARD_DAMAGE := 25.0
const GUARD_REFILL_S := 0.6   # Tick damage to the guard is forgotten after this long without a shot
var guard: float = GUARD_MAX
var _tick_t: float = 0.0
var breaks: int = 0

func guard_up() -> bool:
	return guard > 0.0 and not state_name in [&"stagger", &"airborne", &"knockdown", &"dead"]

func _physics_process(delta: float) -> void:
	if _tick_t > 0.0:
		_tick_t -= delta * time_scale_here()
		if _tick_t <= 0.0 and guard > 0.0:
			guard = GUARD_MAX
	super(delta)

func receive_hit(info: HitInfo) -> bool:
	if not is_alive() or warp_left > 0.0:
		return false
	if not guard_up():
		return super(info)
	var from := info.source.global_position - global_position if info.source != null else facing()
	from.y = 0
	if from.length() > 0.1 and facing().dot(from.normalized()) < -0.1 and info.move_id != &"helm_breaker":
		return _take(info)   # behind him: no shield there
	if BREAKERS.has(info.move_id):
		_break_guard()
		return _take(info)
	if info.move_id == &"tick":
		guard -= TICK_GUARD_DAMAGE
		_tick_t = GUARD_REFILL_S
		if guard <= 0.0:
			_break_guard()
			return _take(info)
	_blocked(info)
	return false

## Damage without launching him (he only leaves the ground once the guard is broken).
func _take(info: HitInfo) -> bool:
	health.damage(info.damage)
	hits_taken += 1
	Events.hit_landed.emit(info.source, self, info.damage)
	visual.flash(0.05, Color(1.0, 0.9, 0.75, 0.3))   # a blink, not a solid orange figure (D12)
	HitSpark.spawn(get_tree().current_scene, global_position + Vector3(0, 1.1, 0))
	HitStop.request(self, info.hitstop_s)
	if health.is_dead():
		_die(info)
	return true

func _blocked(info: HitInfo) -> void:
	var at := global_position + Vector3(0, 1.3, 0) + facing() * 0.6
	HitSpark.spawn(get_tree().current_scene, at, Color(1.0, 0.7, 0.2), 1.4)
	PopText.spawn(get_tree().current_scene, at, "BLOCK", Color(1.0, 0.7, 0.2))
	Sfx.play(get_tree().current_scene, "block", global_position)
	HitStop.request(self, info.hitstop_s * 0.5)

func _break_guard() -> void:
	guard = 0.0
	breaks += 1
	hitbox.set_active(false)
	release_token()
	PopText.spawn(get_tree().current_scene, global_position + Vector3(0, 2.2, 0), "GUARD BREAK", Color(0.3, 1.0, 1.0))
	Sfx.play(get_tree().current_scene, "break", global_position)
	Events.guard_broken.emit(self)
	change_state(&"stagger")

func debug_kill() -> void:
	guard = 0.0
	super()
