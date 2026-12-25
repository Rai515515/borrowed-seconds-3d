class_name Campaign
extends RefCounted
## The whole game in order. A mission's id is its file number and save key (they never change); its place in ORDER is the
## number the player sees. Four acts, three towns.
const ORDER: Array[String] = ["1", "2", "3", "6", "7", "8", "9", "10", "4", "11", "12", "5"]
const ACTS := {
	"1": 1, "2": 1, "3": 1, "6": 2, "7": 2, "8": 2, "9": 3, "10": 3, "4": 3, "11": 4, "12": 4, "5": 4}
const ACT_NAMES := {1: "ACT ONE: FIRST LOAN", 2: "ACT TWO: LOW TIDE", 3: "ACT THREE: WINDER'S ROW", 4: "ACT FOUR: THE TOWER"}
## town id -> [name, scene, missions that start here]
const TOWNS := {
	"market": ["The Night Market", "res://levels/hub/hub.tscn", ["1", "2", "3", "4", "11", "12", "5"]],
	"tide": ["Low Tide", "res://levels/towns/low_tide.tscn", ["6", "7", "8"]],
	"row": ["Winder's Row", "res://levels/towns/winders_row.tscn", ["9", "10"]],
}
const TOWN_ORDER: Array[String] = ["market", "tide", "row"]
## Cleared mission that opens the road to a town.
const TOWN_KEY := {"market": "", "tide": "3", "row": "8"}
## One ending for everybody; the extra scene after it opens on EITHER road: S or better everywhere, or hardly anything borrowed in the whole game.
const GOOD_RANK := 4                 # index in StyleMeter.RANKS: S
const GOOD_BORROWED := 30.0          # seconds past zero, best run of each mission added up

static func number(id: String) -> int:
	return ORDER.find(id) + 1

static func before(id: String) -> String:
	var i := ORDER.find(id)
	return ORDER[i - 1] if i > 0 else ""

static func town_of(id: String) -> String:
	for t in TOWN_ORDER:
		if (TOWNS[t][2] as Array).has(id):
			return t
	return "market"

## The save, reached without the autoload name so plain script tests can load this file too.
static func _save() -> SaveModel:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Save").model

static func town_open(t: String) -> bool:
	return TOWN_KEY[t] == "" or _save().cleared(TOWN_KEY[t])

## The first mission without a clear; the last one once everything is done.
static func next_mission() -> String:
	for id in ORDER:
		if not _save().cleared(id):
			return id
	return ORDER[-1]

static func missions_of(t: String) -> Array:
	return TOWNS[t][2]
