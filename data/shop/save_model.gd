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
var music_vol: float = 7.0       # 0..10, pause menu
var sound_vol: float = 8.0
var ending: String = ""          # "restored" once the Dial is mended (older saves: "pay", "break", "gift")
var borrowed: Dictionary = {}     # mission id -> fewest seconds borrowed past zero in one clear
var falls: int = 0                # every time he went down, all game: somebody has been counting
var town: String = "market"       # where he is: Continue starts here
var jobs: Dictionary = {}         # side job id -> "open" / "ready" / "done"
var coat: String = ""             # coat colour bought from the tailor, worn
var best_floor: int = 0           # Overtime: highest floor cleared
var touch: Dictionary = {}        # BATCH 2 P1.3: touch control settings (TouchSettings.to_dict())
var _extra: Dictionary = {}       # keys from a newer save that this build does not know

func level(attr: String) -> int:
	# Saves from another build or a damaged record must never index outside the
	# current shop's attribute ladder when spawning the player or drawing HUD.
	var raw: Variant = levels.get(attr, 0)
	return clampi(int(raw), 0, 3) if raw is int or raw is float or raw is String else 0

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
	if ShopData.COATS.has(id):
		return -1 if owns(id) else ShopData.COATS[id]["price"]
	return -1

func buy(id: String) -> bool:
	var p := price(id)
	if p < 0 or chips < p:
		return false
	chips -= p
	if ShopData.ATTRIBUTES.has(id):
		levels[id] = level(id) + 1
	elif ShopData.MOVES.has(id) or ShopData.COATS.has(id):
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

## Missions open in the order of Campaign.ORDER; the first always, and whatever an older save has already cleared.
func unlocked(mission: Variant) -> bool:
	var before := Campaign.before(str(mission))
	return before == "" or cleared(before) or cleared(str(mission))

## Seconds borrowed past zero, best run of every mission added up (a mission never played counts as nothing).
func borrowed_total() -> float:
	var sum := 0.0
	for k in borrowed:
		sum += float(borrowed[k])
	for id in Campaign.ORDER:            # cleared on an old save, before anybody counted
		if cleared(id) and not borrowed.has(id):
			sum += 10.0
	return sum

func note_borrowed(mission: String, amount: float) -> void:
	if not borrowed.has(mission) or amount < float(borrowed[mission]):
		borrowed[mission] = snappedf(amount, 0.1)

## The earned last scene: S or better on every mission, OR hardly anything borrowed. `last` = this run's grade for the finale.
func gift_open(last: String) -> bool:
	var all_s := true
	for id in Campaign.ORDER:
		var best := StyleMeter.RANKS.find(best_rank_of(id))
		if id == Campaign.ORDER[-1]:
			best = maxi(best, StyleMeter.RANKS.find(last))
		if best < Campaign.GOOD_RANK:
			all_s = false
	return all_s or borrowed_total() <= Campaign.GOOD_BORROWED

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
	d["borrowed"] = borrowed
	d["falls"] = falls
	d["town"] = town
	d["jobs"] = jobs
	d["coat"] = coat
	d["music_vol"] = music_vol
	d["sound_vol"] = sound_vol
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
	if ending in ["pay", "break", "gift"]:
		ending = "restored"
	best_floor = int(d.get("best_floor", 0))
	borrowed = d.get("borrowed", {}) if d.get("borrowed") is Dictionary else {}
	falls = int(d.get("falls", 0))
	town = String(d.get("town", "market"))
	jobs = d.get("jobs", {}) if d.get("jobs") is Dictionary else {}
	coat = String(d.get("coat", ""))
	music_vol = clampf(float(d.get("music_vol", 7.0)), 0.0, 10.0)
	sound_vol = clampf(float(d.get("sound_vol", 8.0)), 0.0, 10.0)
	touch = d.get("touch", {}) if d.get("touch") is Dictionary else {}
	_extra = {}
	for k in d:
		if not ["music_vol", "sound_vol", "chips", "levels", "moves", "items", "missions_cleared", "best_rank", "best_time",
				"overtime_unlocked", "talked", "touch", "best_floor", "ending",
				"borrowed", "falls", "town", "jobs", "coat"].has(k):
			_extra[k] = d[k]
