extends Node
## Style ranks D..SSS (docs/GDD.md "Style meter"). Hit adds points x variety multiplier; getting hit drops 2 ranks;
## points decay every second, faster at high ranks. Pure maths + `rank_changed` so it unit-tests without the engine.
signal rank_changed(rank: String)
const RANKS: Array[String] = ["D", "C", "B", "A", "S", "SS", "SSS"]
const THRESHOLDS: Array[int] = [0, 100, 250, 450, 700, 1000, 1400]
## points lost per second at each rank (starting values, tune in playtests)
const DECAY: Array[float] = [3.0, 6.0, 10.0, 14.0, 18.0, 24.0, 30.0]
const VARIETY_WINDOW := 6
const REPEAT_LIMIT := 3
const REPEAT_MULT := 0.15   # was 0.3; lowered so spam still stays <= B with the slower decay
const AIR_MULT := 1.5
const PERFECT_DODGE_BONUS := 40.0
const GUARD_BREAK_BONUS := 50.0
const CHAIN_BONUS := 60.0   # launcher -> air string -> helm breaker
var _chain: int = 0
var points: float = 0.0
var decay_mult: float = 1.0   # "Rush Hour" halves it
var rank_index: int = 0
var best_rank_index: int = 0
var _recent: Array[StringName] = []

func rank() -> String:
	return RANKS[rank_index]

## 0..1 progress from this rank's threshold to the next (1.0 at SSS).
func progress_to_next() -> float:
	if rank_index >= RANKS.size() - 1:
		return 1.0
	var lo := float(THRESHOLDS[rank_index])
	var hi := float(THRESHOLDS[rank_index + 1])
	return clampf((points - lo) / (hi - lo), 0.0, 1.0)

func rank_for_points(p: float) -> int:
	var r := 0
	for i in THRESHOLDS.size():
		if p >= float(THRESHOLDS[i]):
			r = i
	return r

## Returns the points actually gained (after the variety multiplier).
func add_hit(move_id: StringName, base_points: float, airborne: bool = false) -> float:
	if move_id == &"launcher":
		_chain = 1
	elif _chain >= 1 and String(move_id).begins_with("air_"):
		_chain = 2
	elif move_id == &"helm_breaker":
		if _chain == 2:
			points += CHAIN_BONUS
		_chain = 0
	elif move_id != &"tick":
		_chain = 0
	_recent.append(move_id)
	if _recent.size() > VARIETY_WINDOW:
		_recent.pop_front()
	var same := 0
	for m in _recent:
		if m == move_id:
			same += 1
	var mult := REPEAT_MULT if same >= REPEAT_LIMIT else 1.0
	var gained := base_points * mult * (AIR_MULT if airborne else 1.0)
	points += gained
	_update_rank()
	return gained

## Flat style reward for a skill move (perfect dodge, guard break, returned orb...).
func add_bonus(p: float) -> void:
	points += p
	_update_rank()

## The player got hit: drop 2 ranks (points go to the bottom of the new rank).
func player_hit() -> void:
	var target := maxi(rank_index - 2, 0)
	points = minf(points, float(THRESHOLDS[target]))
	_recent.clear()
	_chain = 0
	_update_rank()

func advance(dt: float) -> void:
	if points <= 0.0:
		return
	points = maxf(points - DECAY[rank_index] * decay_mult * dt, 0.0)
	_update_rank()

func reset() -> void:
	points = 0.0
	_chain = 0
	_recent.clear()
	var old := rank_index
	rank_index = 0
	best_rank_index = 0
	if old != 0:
		rank_changed.emit(RANKS[0])

func _update_rank() -> void:
	var r := rank_for_points(points)
	if r != rank_index:
		rank_index = r
		best_rank_index = maxi(best_rank_index, r)
		rank_changed.emit(RANKS[r])
	best_rank_index = maxi(best_rank_index, rank_index)

func _process(delta: float) -> void:
	advance(delta)
