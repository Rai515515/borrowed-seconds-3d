class_name SaveModel
extends RefCounted
## What is saved between missions, and the buying rules (pure: unit-tested).
var chips: int = 0
var levels: Dictionary = {}       # attribute id -> 0..3
var moves: Dictionary = {}        # move id -> true
var items: Dictionary = {}        # consumable id -> 0/1 carried
# Draft 3 hub keys (H7). Older saves load with defaults and are never wiped.
var missions_cleared: int = 0     # how many mission clears are on this save
var best_rank: Dictionary = {}    # mission id ("1") -> best rank letter (D..SSS)
var best_time: Dictionary = {}    # mission id ("1") -> best clear time in seconds
var overtime_unlocked: bool = false
var talked_flags: Dictionary = {} # talked_* flags: flag name -> true
var ending: String = ""          # the last ending chosen: "pay", "break", "gift" (the hub shows it)
var best_floor: int = 0           # Overtime: highest floor cleared
var touch: Dictionary = {}        # BATCH 2 P1.3: touch control settings (TouchSettings.to_dict())
var _extra: Dictionary = {}       # keys from a newer save that this build does not know

func level(attr: String) -> int:
	return int(levels.get(attr, 0))

func value(attr: String) -> float:
	return float(ShopData.ATTRIBUTES[attr]["values"][level(attr)])

func owns(move: String) -> bool:
	return bool(moves.get(move, false))

func carried(item: String) -> bool:
	return int(items.get(item, 0)) > 0

## Price of the next purchase of `id`, or -1 if there is nothing left to buy.
func price(id: String) -> int:
	if ShopData.ATTRIBUTES.has(id):
		return ShopData.ATTRIBUTES[id]["prices"][level(id)] if level(id) < 3 else -1
	if ShopData.MOVES.has(id):
		return -1 if owns(id) else ShopData.MOVES[id]["price"]
	if ShopData.CONSUMABLES.has(id):
		return -1 if carried(id) else ShopData.CONSUMABLES[id]["price"]
	return -1

func buy(id: String) -> bool:
	var p := price(id)
	if p < 0 or chips < p:
		return false
	chips -= p
	if ShopData.ATTRIBUTES.has(id):
		levels[id] = level(id) + 1
	elif ShopData.MOVES.has(id):
		moves[id] = true
	else:
		items[id] = 1
	return true

func use_item(item: String) -> bool:
	if not carried(item):
		return false
	items[item] = 0
	return true

## Record a mission clear: count it, keep the best rank and the best (lowest) time, unlock Overtime.
func record_clear(mission: String, rank: String, time_s: float) -> void:
	missions_cleared += 1
	var prev_rank := String(best_rank.get(mission, ""))
	if prev_rank == "" or StyleMeter.RANKS.find(rank) > StyleMeter.RANKS.find(prev_rank):
		best_rank[mission] = rank
	var prev_time := float(best_time.get(mission, 0.0))
	if prev_time <= 0.0 or time_s < prev_time:
		best_time[mission] = time_s
	overtime_unlocked = true

func best_rank_of(mission: String) -> String:
	return String(best_rank.get(mission, ""))

func best_time_of(mission: String) -> float:
	return float(best_time.get(mission, 0.0))

func cleared(mission: String) -> bool:
	return best_rank_of(mission) != ""

## Missions open in order; "1" always.
func unlocked(mission: int) -> bool:
	return mission <= 1 or cleared(str(mission - 1))

## The hidden ending: SS or better on every mission. `last` = this run's grade for Mission 5.
func gift_open(last: String) -> bool:
	for i in range(1, 5):
		if StyleMeter.RANKS.find(best_rank_of(str(i))) < 5:
			return false
	return StyleMeter.RANKS.find(last) >= 5 or StyleMeter.RANKS.find(best_rank_of("5")) >= 5

func talked(flag: String) -> bool:
	return bool(talked_flags.get(flag, false))

func mark_talked(flag: String) -> void:
	talked_flags[flag] = true

func to_dict() -> Dictionary:
	var d := _extra.duplicate()
	d["chips"] = chips
	d["levels"] = levels
	d["moves"] = moves
	d["items"] = items
	d["missions_cleared"] = missions_cleared
	d["best_rank"] = best_rank
	d["best_time"] = best_time
	d["overtime_unlocked"] = overtime_unlocked
	d["talked"] = talked_flags
	d["touch"] = touch
	d["ending"] = ending
	d["best_floor"] = best_floor
	return d

func from_dict(d: Dictionary) -> void:
	chips = int(d.get("chips", 0))
	levels = d.get("levels", {}) if d.get("levels") is Dictionary else {}
	moves = d.get("moves", {}) if d.get("moves") is Dictionary else {}
	items = d.get("items", {}) if d.get("items") is Dictionary else {}
	missions_cleared = int(d.get("missions_cleared", 0))
	best_rank = d.get("best_rank", {}) if d.get("best_rank") is Dictionary else {}
	best_time = d.get("best_time", {}) if d.get("best_time") is Dictionary else {}
	overtime_unlocked = bool(d.get("overtime_unlocked", false))
	talked_flags = d.get("talked", {}) if d.get("talked") is Dictionary else {}
	ending = String(d.get("ending", ""))
	best_floor = int(d.get("best_floor", 0))
	touch = d.get("touch", {}) if d.get("touch") is Dictionary else {}
	_extra = {}
	for k in d:
		if not ["chips", "levels", "moves", "items", "missions_cleared", "best_rank", "best_time",
				"overtime_unlocked", "talked", "touch", "best_floor", "ending"].has(k):
			_extra[k] = d[k]
