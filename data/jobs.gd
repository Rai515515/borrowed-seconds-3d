class_name Jobs
extends RefCounted
## Side jobs: small favours for people in the towns. kind "fight" = one arena with a rule, paid when you walk out;
## "deliver" = carry something to another person; "find" = hidden boxes in missions.
## rule: "" none, "time" beat `limit` seconds, "clean" take less than `limit` damage, "fists" Gauntlets only, "hold" survive.
const LIST := {
	"rats": {"name": "RATS WITH CLOCKS", "town": "market", "giver": "sefa", "after": "1", "kind": "fight", "rule": "", "pay": 250,
		"ask": "\"They wind themselves up in my cellar. All night. Tick tick tick.\"\n\nClear Sefa's cellar.",
		"done": [["SEFA", "Quiet. Oh, that is lovely. Now I can hear the neighbours."]],
		"waves": ["clocker rusher", "clocker clocker rusher pinger", "rusher rusher rusher clocker"]},
	"soup": {"name": "HOT SOUP", "town": "market", "giver": "ito", "after": "3", "kind": "deliver", "to": "oru", "pay": 200, "item": "broth",
		"ask": "\"Captain Oru, in Low Tide. She has not eaten properly since the port shut. Do not run with it.\"\n\nCarry a bowl of soup to Oru.",
		"got": [["ORU", "Ito's? He remembered the chilli. Tell that man I will marry him. Tell Wen I am joking."]],
		"done": [["ITO", "She liked it? Of course she liked it."]]},
	"bombs": {"name": "BOMB DISPOSAL", "town": "tide", "giver": "marrow", "after": "6", "kind": "fight", "rule": "time", "limit": 100.0, "pay": 350, "item": "charm",
		"ask": "\"Crate of walking bombs broke open in my yard. I would go, but I like my eye.\"\n\nClear them out in under 100 seconds. Tip: make them blow each other up.",
		"done": [["MARROW", "And the shed is still standing! Mostly. Here, for luck."]],
		"waves": ["ticker ticker ticker clocker", "ticker ticker harpooner clocker", "ticker ticker ticker ticker deckhand"]},
	"lift": {"name": "HEAVY LIFTING", "town": "tide", "giver": "bram", "after": "7", "kind": "fight", "rule": "fists", "pay": 400,
		"ask": "\"I bet the crew you could clear the yard with your bare hands. Big hands count.\"\n\nGauntlets only.",
		"done": [["BRAM", "I won so much money. You can have some of it."]],
		"waves": ["bailiff clocker", "deckhand bailiff", "bailiff deckhand clocker clocker"]},
	"lens": {"name": "A SMALL PARCEL", "town": "tide", "giver": "marrow", "after": "8", "kind": "deliver", "to": "ilse", "pay": 250,
		"ask": "\"A lens for an old friend. Winder's Row, the shop with the wrong clock. Do not say it is from me.\"\n\nCarry the lens to Ilse.",
		"got": [["ILSE", "From Marrow. He always says not to say. Forty years, and he still sends lenses."]],
		"done": [["MARROW", "Did she smile? No, do not tell me. Did she?"]]},
	"dress": {"name": "NO HOLES IN THE COAT", "town": "row", "giver": "tansy", "after": "8", "kind": "fight", "rule": "clean", "limit": 40.0, "pay": 450,
		"ask": "\"You are wearing my new cut. If it comes back with a hole in it, I cry, and then I bill you.\"\n\nWin while taking less than 40 damage.",
		"done": [["TANSY", "Not a thread out of place! You may live."]],
		"waves": ["rusher rusher clocker", "skipper clocker winder", "lancer rusher"]},
	"night": {"name": "NIGHT WATCH", "town": "row", "giver": "ilse", "after": "9", "kind": "fight", "rule": "hold", "limit": 60.0, "pay": 450, "item": "tea",
		"ask": "\"They come for my clocks at eleven. I am seventy-five. You are not.\"\n\nHold the square for one minute.",
		"done": [["ILSE", "You held a door for me when you were four, too. You charged me a biscuit."]],
		"mix": "clocker skipper rusher ticker winder", "elite": "lancer"},
	"kite": {"name": "THE KITE", "town": "market", "giver": "orin", "after": "4", "kind": "find", "flags": ["secret_m10_cache_01", "secret_m4_cache_01"], "pay": 600,
		"ask": "\"There was a kite. Red one. It came down in two halves, and I never found either.\"\n\nHidden boxes: one in THE OLD WORKSHOP, one in FORECLOSURE (behind a cracked wall).",
		"done": [["ORIN", "That is it. That is MY kite."], ["MARA", "He is crying. Nobody look."]]},
	"gold": {"name": "THE GOLD LIST", "town": "market", "giver": "orin", "after": "4", "kind": "fight", "rule": "", "pay": 800,
		"ask": "\"I trained the ones with gold on them. I know where they drink. I would like them to stop.\"\n\nEvery enemy is an elite.",
		"done": [["ORIN", "All of them? I am a very good teacher. And you are a very bad influence."]],
		"waves": ["clocker+ rusher+", "winder+ clocker+", "bailiff+ skipper+", "deckhand+ lancer+"]},
}

static func state(id: String) -> String:
	return String(Save.model.jobs.get(id, ""))

## Offered now? (its mission is done and it was never taken)
static func offered(id: String) -> bool:
	return state(id) == "" and Save.model.cleared(LIST[id]["after"])

static func ready_to_pay(id: String) -> bool:
	if state(id) != "open":
		return false
	if LIST[id]["kind"] == "find":
		return (LIST[id]["flags"] as Array).all(func(f: String) -> bool: return Save.model.talked(f))
	return false

static func take(id: String) -> void:
	Save.model.jobs[id] = "open"
	Save.write()

static func set_ready(id: String) -> void:
	Save.model.jobs[id] = "ready"
	Save.write()

static func pay(id: String) -> void:
	Save.model.jobs[id] = "done"
	Save.model.chips += int(LIST[id]["pay"])
	if LIST[id].has("item"):
		Save.model.items[LIST[id]["item"]] = 1
	Save.write()

static func waves_for(id: String) -> MissionWaves:
	var j: Dictionary = LIST[id]
	var w := MissionWaves.new()
	w.hold_arena = -1
	var late := Campaign.number(j["after"])
	w.hp_mult = 1.0 + 0.03 * late
	w.dmg_mult = 0.95 + 0.02 * late
	var list: Array = []
	for t in j.get("waves", []):
		list.append(PackedStringArray((t as String).split(" ")))
	w.arenas = [list]
	if j["rule"] == "hold":
		w.hold_arena = 0
		w.hold_s = j["limit"]
		w.hold_alive = 4
		w.hold_mix = PackedStringArray((j["mix"] as String).split(" "))
		w.hold_elite = j["elite"]
	return w
