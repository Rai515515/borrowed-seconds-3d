extends SceneTree
## H7: save keys missions_cleared, best_rank[m], best_time[m], overtime_unlocked, talked_* flags.
## Old saves load with defaults and keep their Chips / levels / moves / items.
var fails := 0

func check(ok: bool, msg: String) -> void:
	if not ok:
		fails += 1
		push_error("FAIL " + msg)

func _init() -> void:
	var s := SaveModel.new()
	check(s.missions_cleared == 0 and not s.overtime_unlocked and s.best_rank.is_empty() and s.best_time.is_empty(), "a fresh save has no clears")
	check(s.best_rank_of("1") == "" and s.best_time_of("1") == 0.0, "fresh best rank/time are empty")
	check(not s.talked("mara_first"), "fresh talked flag is false")
	# first clear
	s.chips = 500
	s.record_clear("1", "D", 500.0)
	check(s.missions_cleared == 1 and s.overtime_unlocked, "first clear counts and unlocks Overtime")
	check(s.best_rank_of("1") == "D" and s.best_time_of("1") == 500.0, "first clear sets best rank and time")
	# better clear: better rank, faster time
	s.record_clear("1", "S", 400.0)
	check(s.missions_cleared == 2 and s.best_rank_of("1") == "S" and s.best_time_of("1") == 400.0, "better clear replaces both bests")
	# worse clear: bests stay
	s.record_clear("1", "C", 600.0)
	check(s.missions_cleared == 3 and s.best_rank_of("1") == "S" and s.best_time_of("1") == 400.0, "worse clear keeps best rank and time")
	# faster but lower rank: only time improves
	s.record_clear("1", "B", 350.0)
	check(s.best_rank_of("1") == "S" and s.best_time_of("1") == 350.0, "faster lower-rank clear improves time only")
	# talked flags
	s.mark_talked("mara_first")
	check(s.talked("mara_first") and not s.talked("ito_thanks"), "talked flag set once")
	# JSON round trip (ints become floats, keys become strings)
	var copy := SaveModel.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	check(copy.chips == 500 and copy.missions_cleared == 4 and copy.best_rank_of("1") == "S", "survives saving")
	check(absf(copy.best_time_of("1") - 350.0) < 0.001 and copy.overtime_unlocked and copy.talked("mara_first"), "time, overtime and talked survive saving")
	# old save (only Draft 2 keys): never wiped, new keys get defaults
	var old := SaveModel.new()
	old.from_dict({"chips": 42, "levels": {"vitality": 2}, "moves": {"rewind_step": true}, "items": {"patch": 1}})
	check(old.chips == 42 and old.level("vitality") == 2 and old.owns("rewind_step") and old.carried("patch"), "old save keeps Chips, levels, moves, items")
	check(old.missions_cleared == 0 and not old.overtime_unlocked and not old.talked("x"), "old save gets default new keys")
	# Corrupt/future attribute levels cannot crash loadout or shop access.
	var malformed := SaveModel.new()
	malformed.from_dict({"levels": {"vitality": 77, "edge": -5, "reserve": [1]}})
	check(malformed.level("vitality") == 3 and malformed.value("vitality") == 200.0, "out of range vitality stays within the ladder")
	check(malformed.level("edge") == 0 and malformed.level("reserve") == 0, "negative and invalid attribute values safely default")
	# unknown future keys are kept when saving again
	var future := SaveModel.new()
	future.from_dict({"chips": 7, "new_thing": 99, "missions_cleared": 2})
	check(future.missions_cleared == 2 and int(future.to_dict().get("new_thing", 0)) == 99, "unknown keys from a newer save are kept")
	# BATCH 2 P1.3: touch settings round trip + old save without them
	const TS := preload("res://data/touch/touch_settings.gd")
	TS.reset()
	TS.set_value("button_scale", 1.05)
	TS.set_value("opacity", 0.6)
	TS.set_value("stick_mm", 13.0)
	TS.set_value("cam_sens", 0.006)
	var tsave := SaveModel.new()
	tsave.touch = TS.to_dict()
	var treload := SaveModel.new()
	treload.from_dict(JSON.parse_string(JSON.stringify(tsave.to_dict())))
	TS.reset()
	TS.from_dict(treload.touch)
	check(absf(TS.button_scale - 1.05) < 0.001 and absf(TS.opacity - 0.6) < 0.001 and absf(TS.stick_mm - 13.0) < 0.01
		and absf(TS.cam_sens - 0.006) < 0.0001, "touch settings survive save and reload")
	TS.from_dict(old.touch)   # old save has no "touch" key
	check(absf(TS.button_scale - TS.DEFAULTS["button_scale"]) < 0.0001 and absf(TS.cam_sens - TS.DEFAULTS["cam_sens"]) < 0.00001,
		"old save without touch settings loads with the defaults")
	TS.reset()
	if fails == 0:
		print("unit save ok")
	quit(1 if fails > 0 else 0)
