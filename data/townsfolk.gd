class_name Townsfolk
extends RefCounted
## Who stands where, what they say, what they sell. Lines: the LAST entry whose mission is cleared wins ("" = from the start,
## "end" = after an ending). `from` / `until`: missions that make a person appear or leave. Positions are Godot x, z.
const PEOPLE := {
	"market": [
		{"id": "pip", "name": "Pip", "kind": "courier", "at": [3.4, 12.4], "from": "3", "travel": true, "lines": {
			"3": [["PIP", "Where to? I know every road, every roof, and one very unfriendly dog."]],
			"4": [["PIP", "My daughter says I should charge you. I said we are past that."]]}},
		{"id": "sefa", "name": "Old Sefa", "kind": "citizen_b", "gear": "shawl", "tint": Color(0.9, 0.8, 0.85), "at": [-6.0, -8.8], "lines": {
			"": [["SEFA", "I sold my Sundays, dear. All of them. You do not miss them until Monday."]],
			"3": [["SEFA", "They say a boy built the first Dial, so people could GIVE. Then the city got hold of it."]],
			"8": [["SEFA", "Your arm is glowing. It suits you."]],
			"4": [["SEFA", "It was you, was it? The clever boy. Hm. Then you go and mend it."]],
			"end": [["SEFA", "It is Sunday. I had forgotten how long they are."]]}},
		{"id": "wen", "name": "Wen", "kind": "citizen_b", "gear": "wife", "tint": Color(1.0, 0.92, 0.85), "at": [6.4, -11.6], "from": "3", "lines": {
			"3": [["WEN", "He told them where you were, and then he made soup for you every night. He is a fool. He is my fool."], ["WEN", "Forgive him or do not. But eat."]],
			"8": [["WEN", "That sister of yours. Is she eating? She does not sound like she is eating."]],
			"4": [["WEN", "Mara! You are thin. Sit. Orin, you too. Sit, sit."]],
			"end": [["WEN", "There is always one bowl too many now. I like it."]]}},
		{"id": "nilo", "name": "Nilo", "kind": "citizen_a", "gear": "child", "scale": 0.68, "at": [4.9, -10.2], "from": "3", "lines": {
			"3": [["NILO", "Papa says you kicked a door and it stayed kicked. Teach me."]],
			"6": [["NILO", "Did you see a crab?"]],
			"4": [["NILO", "The scary one fixed my kite! He is not even scary! He is just tall!"]],
			"end": [["NILO", "What time is it? It is SOUP time."]]}},
		{"id": "mara_real", "name": "Mara", "kind": "citizen_b", "gear": "mara_real", "tint": Color(0.75, 0.8, 0.95), "at": [-7.6, 8.2], "from": "4", "lines": {
			"4": [["MARA", "I grew up right there. That is my crate. Somebody has put cabbages on it."]],
			"11": [["MARA", "I am not nervous. You are nervous. Buy something from the shop."]],
			"12": [["MARA", "One key, five archives, three idiots. We have never been better prepared."]],
			"end": [["MARA", "The sign is up. It says REPAIRS. Orin painted it, so it is a little to the left."]]}},
		{"id": "orin", "name": "Orin", "kind": "citizen_a", "gear": "orin", "tint": Color(0.85, 0.7, 0.65), "at": [-4.6, 7.0], "from": "4", "lines": {
			"4": [["ORIN", "I hit you with a scythe eleven times. I counted. Let me buy you a drink."]],
			"12": [["ORIN", "I stood in front of him every day, and I never once saw his face. He made sure of it."]],
			"end": [["ORIN", "I took up kites again. Badly."]]}},
		{"id": "oru_m", "name": "Captain Oru", "kind": "citizen_a", "gear": "oru", "at": [7.4, 4.6], "from": "4", "lines": {
			"4": [["ORU", "Whole crew came inland for this. We do not like the ground, it does not move."]],
			"end": [["ORU", "Free ferry today. Tomorrow too. I have not decided about Thursday."]]}},
		{"id": "ilse_m", "name": "Ilse", "kind": "citizen_b", "gear": "ilse", "scale": 0.92, "at": [4.6, 6.4], "from": "4", "store": "workshop", "lines": {
			"4": [["ILSE", "I have brought my tools. Somebody has to keep you in one piece."]],
			"end": [["ILSE", "I taught all three of you to hold a file. Not one of you holds it right."]]}},
	],
	"tide": [
		{"id": "pip", "name": "Pip", "kind": "courier", "at": [4.0, 5.0], "travel": true, "lines": {
			"": [["PIP", "Low Tide. Mind the planks. Mind the gulls. Mind Bram."]]}},
		{"id": "oru", "name": "Captain Oru", "kind": "citizen_a", "gear": "oru", "at": [4.2, -29.0], "until": "4", "lines": {
			"": [["ORU", "Port is shut, crew is in cages, and my tea is cold. In that order of importance. No, tea first."]],
			"6": [["ORU", "She floats. That is all I promise."]],
			"7": [["ORU", "Bank is out past the breakwater. It drowns twice a day. Bring boots."]],
			"8": [["ORU", "The Harbourmaster wrote me an apology. In triplicate."]]}},
		{"id": "marrow", "name": "Marrow", "kind": "citizen_a", "gear": "marrow", "tint": Color(0.8, 0.8, 0.85), "at": [-12.4, -10.0], "store": "gunsmith", "lines": {
			"": [["MARROW", "That is a Tick you are carrying. Nice little thing. Shoots like it is sorry."]],
			"8": [["MARROW", "The Tower buys my lenses by the crate. For their cameras. I grind them a little wrong. Do not tell them."]],
			"end": [["MARROW", "I sent a lens without a note, and it came back with a note. I may faint."]]}},
		{"id": "galley", "name": "Bosun Kaz", "kind": "citizen_b", "gear": "cap", "tint": Color(1.0, 0.8, 0.6), "at": [12.4, -10.0], "store": "galley", "lines": {
			"": [["KAZ", "Eel on a stick. Do not ask what the stick is."]],
			"8": [["KAZ", "Tide is behaving again. Eels are annoyed about it."]]}},
		{"id": "bram", "name": "Bram", "kind": "citizen_a", "gear": "cap", "tint": Color(0.7, 0.85, 0.8), "at": [-8.0, -22.0], "clip": "Idle_Talking", "lines": {
			"": [["BRAM", "They pay us in minutes. I work ten hours for nine. Do the sum."]],
			"6": [["BRAM", "You are the one who hit the crane! I loved that crane. Good hit, though."]]}},
		{"id": "lio", "name": "Lio", "kind": "citizen_a", "gear": "child", "scale": 0.72, "at": [8.6, -20.4], "lines": {
			"": [["LIO", "I light the lamps. If they all go out at once, that is not me, that is the Harbourmaster."]],
			"7": [["LIO", "Your sister was on the radio last night. It sounded like her. It did not sound like HER."]],
			"8": [["LIO", "I TOLD you it was not her."]]}},
		{"id": "net_a", "name": "Net-mender", "kind": "citizen_b", "gear": "shawl", "tint": Color(0.7, 0.9, 1.0), "at": [-3.6, -14.0], "lines": {
			"": [["NET-MENDER", "My husband sold ten years to buy the boat. Then they took the boat. I kept the net."]],
			"end": [["NET-MENDER", "He is back! Ten years older and just as late for dinner!"]]}},
	],
	"row": [
		{"id": "pip", "name": "Pip", "kind": "courier", "at": [4.0, 5.0], "travel": true, "lines": {
			"": [["PIP", "Winder's Row. Everybody here is on time. It is unsettling."]]}},
		{"id": "mara_real", "name": "Mara", "kind": "citizen_b", "gear": "mara_real", "tint": Color(0.75, 0.8, 0.95), "at": [-3.4, -15.0], "until": "4", "lines": {
			"": [["MARA", "Archive, then the workshop. And Dexter? Do not go anywhere without telling me. I mean it."]],
			"9": [["MARA", "Four nights in a clock shop. I can tell you the time to the second. It is boring."]],
			"10": [["MARA", "Orin used to do a voice for the heater. I keep thinking about the voice."]]}},
		{"id": "ilse", "name": "Ilse", "kind": "citizen_b", "gear": "ilse", "scale": 0.92, "at": [-12.0, -25.0], "store": "workshop", "lines": {
			"": [["ILSE", "Dexter. You left a kettle on in this shop once. I turned it off."]],
			"9": [["ILSE", "You three used to sit on my step and argue about string. The boy with the kite always lost."]],
			"end": [["ILSE", "I have stopped all my clocks. Just for today. Listen."]]}},
		{"id": "tansy", "name": "Tansy", "kind": "citizen_b", "gear": "tansy", "at": [12.0, -12.0], "store": "tailor", "lines": {
			"": [["TANSY", "Who made that coat? No, do not tell me. I would have to go and shout at them."]],
			"10": [["TANSY", "I am making something for Orin. He is a forty-four long and two-thirds metal."]]}},
		{"id": "fenn", "name": "Fenn", "kind": "citizen_a", "gear": "clerk", "at": [8.4, -26.0], "lines": {
			"": [["FENN", "I kept the Tower's books for ten years. The rich have a page called EXEMPTIONS. It is a long page."], ["FENN", "I never met the Regent. His orders came through a tube."]],
			"10": [["FENN", "Nobody on the top floor is ever late, they say. Nobody on the top floor ever pays, either."]]}},
		{"id": "row_a", "name": "Clockmaker", "kind": "citizen_a", "gear": "hood", "at": [-8.0, -11.0], "lines": {
			"": [["CLOCKMAKER", "We used to make clocks that told you the time. Now we make ones that take it."]],
			"end": [["CLOCKMAKER", "First order in years for a clock that only goes \"cuckoo\". I wept."]]}},
		{"id": "row_b", "name": "Gardener", "kind": "citizen_b", "gear": "shawl", "tint": Color(0.75, 0.95, 0.75), "at": [8.6, -7.0], "lines": {
			"": [["GARDENER", "A tree does not know what it owes. That is why I like them."]]}},
	],
}

## First line when you arrive in a town for the first time.
const ARRIVE := {
	"tide": [["PIP", "Low Tide. Captain Oru is the one shouting. She is usually the one shouting."]],
	"row": [["PIP", "Winder's Row. Somebody is waving at you. With both arms."]],
}

static func here(p: Dictionary) -> bool:
	var m: SaveModel = Save.model
	if p.has("ending"):
		return m.ending == p["ending"]
	if p.has("until") and m.cleared(p["until"]):
		return false
	return not p.has("from") or m.cleared(p["from"])

static func lines_for(p: Dictionary) -> Array:
	var best: Array = []
	var best_n := -2
	for k in p["lines"]:
		var n := -1 if k == "" else (99 if k == "end" else Campaign.number(k))
		var ok: bool = k == "" or (Save.model.ending != "" if k == "end" else Save.model.cleared(k))
		if ok and n > best_n:
			best_n = n
			best = p["lines"][k]
	return best
