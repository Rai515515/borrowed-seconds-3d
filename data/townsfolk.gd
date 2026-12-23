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
			"3": [["SEFA", "They say a boy built the Dials. Some clever boy. I hope he sleeps badly."]],
			"8": [["SEFA", "Your arm is glowing. It suits you."]],
			"4": [["SEFA", "It was you, was it? The clever boy. Hm. You did clear my cellar."]],
			"end": [["SEFA", "It is Sunday. I had forgotten how long they are."]]}},
		{"id": "wen", "name": "Wen", "kind": "citizen_b", "gear": "wife", "tint": Color(1.0, 0.92, 0.85), "at": [6.4, -11.6], "from": "3", "lines": {
			"3": [["WEN", "He cried for a week, that man. He gave them your roof, and then he made soup for you every night."], ["WEN", "Forgive him or do not. But eat."]],
			"8": [["WEN", "Mara used to do her homework on that crate. Is she eating?"]],
			"4": [["WEN", "Mara! You are thin. Sit. Orin, you too. Sit, sit."]],
			"end": [["WEN", "Five bowls. I like an uneven table."]]}},
		{"id": "nilo", "name": "Nilo", "kind": "citizen_a", "gear": "child", "scale": 0.68, "at": [4.9, -10.2], "from": "3", "lines": {
			"3": [["NILO", "Grandpa says you broke the good pot. I broke a window. We are the same."]],
			"6": [["NILO", "Did you see a crab?"]],
			"4": [["NILO", "The scary one fixed my kite! He is not even scary! He is just tall!"]],
			"end": [["NILO", "What time is it? It is SOUP time."]]}},
		{"id": "mara_real", "name": "Mara", "kind": "citizen_b", "gear": "mara_real", "tint": Color(0.75, 0.8, 0.95), "at": [-7.6, 8.2], "from": "4", "lines": {
			"4": [["MARA", "I grew up right there. That is my crate. Somebody has put cabbages on it."]],
			"11": [["MARA", "I am not nervous. You are nervous. Buy something from the shop."]],
			"12": [["MARA", "Forty years from now you are a thief with good manners. We have time to fix the first part."]],
			"end": [["MARA", "I am opening a repair shop. You are in it. This is not a question."]]}},
		{"id": "orin", "name": "Orin", "kind": "citizen_a", "gear": "orin", "tint": Color(0.85, 0.7, 0.65), "at": [-4.6, 7.0], "from": "4", "lines": {
			"4": [["ORIN", "I hit you with a scythe eleven times. I counted. Let me buy you a drink."]],
			"12": [["ORIN", "I knew his face. Every day, I knew it, and the mask would tick, and I would not."]],
			"end": [["ORIN", "I took up kites again. Badly."]]}},
		{"id": "oru_m", "name": "Captain Oru", "kind": "citizen_a", "gear": "oru", "at": [7.4, 4.6], "from": "4", "lines": {
			"4": [["ORU", "Whole crew came inland for this. We do not like the ground, it does not move."]],
			"end": [["ORU", "Free ferry today. Tomorrow too. I have not decided about Thursday."]]}},
		{"id": "ilse_m", "name": "Ilse", "kind": "citizen_b", "gear": "ilse", "scale": 0.92, "at": [4.6, 6.4], "from": "4", "store": "workshop", "lines": {
			"4": [["ILSE", "I have brought my tools. Somebody has to keep you in one piece."]],
			"end": [["ILSE", "I taught all three of you. Four, if I count him. He still holds a file wrong."]]}},
		{"id": "old_man", "name": "The old man", "kind": "citizen_a", "gear": "old_man", "at": [8.0, -10.6], "ending": "gift", "lines": {
			"end": [["OLD DEX", "Two eggs. No onion. ...Thank you. I keep forgetting that part."], ["OLD DEX", "Do not borrow, my boy. You would not believe the interest."]]}},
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
			"8": [["MARROW", "Man from the tower came in once. Burn on his hand. Soup, he said. Funny thing to remember."]],
			"end": [["MARROW", "I sent a lens without a note, and it came back with a note. I may faint."]]}},
		{"id": "galley", "name": "Bosun Kaz", "kind": "citizen_b", "gear": "cap", "tint": Color(1.0, 0.8, 0.6), "at": [12.4, -10.0], "store": "galley", "lines": {
			"": [["KAZ", "Eel on a stick. Do not ask what the stick is."]],
			"8": [["KAZ", "Tide is behaving again. Eels are annoyed about it."]]}},
		{"id": "bram", "name": "Bram", "kind": "citizen_a", "gear": "cap", "tint": Color(0.7, 0.85, 0.8), "at": [-8.0, -22.0], "clip": "Idle_Talking", "lines": {
			"": [["BRAM", "They pay us in minutes. I work ten hours for nine. Do the sum."]],
			"6": [["BRAM", "You are the one who hit the crane! I loved that crane. Good hit, though."]]}},
		{"id": "lio", "name": "Lio", "kind": "citizen_a", "gear": "child", "scale": 0.72, "at": [8.6, -20.4], "lines": {
			"": [["LIO", "I light the lamps. If they all go out at once, that is not me, that is the Harbourmaster."]],
			"7": [["LIO", "Your sister is on the radio a lot. She has two voices. Did you know?"]],
			"8": [["LIO", "I TOLD you she had two voices."]]}},
		{"id": "net_a", "name": "Net-mender", "kind": "citizen_b", "gear": "shawl", "tint": Color(0.7, 0.9, 1.0), "at": [-3.6, -14.0], "lines": {
			"": [["NET-MENDER", "My husband sold ten years to buy the boat. Then they took the boat. I kept the net."]],
			"end": [["NET-MENDER", "He is back! Ten years older and just as late for dinner!"]]}},
	],
	"row": [
		{"id": "pip", "name": "Pip", "kind": "courier", "at": [4.0, 5.0], "travel": true, "lines": {
			"": [["PIP", "Winder's Row. Everybody here is on time. It is unsettling."]]}},
		{"id": "mara_real", "name": "Mara", "kind": "citizen_b", "gear": "mara_real", "tint": Color(0.75, 0.8, 0.95), "at": [-3.4, -15.0], "until": "4", "lines": {
			"": [["MARA", "Come here. No, HERE. ...You smell of fish. I missed you, you idiot."], ["MARA", "Ask me something only I know. Good. The umbrella was yours. You still owe me one."]],
			"9": [["MARA", "I hid in a clock shop for four years, and I can tell you the time to the second. It is boring."]],
			"10": [["MARA", "Orin used to do a voice for the heater. I keep thinking about the voice."]]}},
		{"id": "ilse", "name": "Ilse", "kind": "citizen_b", "gear": "ilse", "scale": 0.92, "at": [-12.0, -25.0], "store": "workshop", "lines": {
			"": [["ILSE", "Dexter. You left a kettle on in this shop four years ago. I turned it off."]],
			"9": [["ILSE", "A man came to my door the year you were born. He knew where I keep the key. I never liked it."]],
			"end": [["ILSE", "I have stopped all my clocks. Just for today. Listen."]]}},
		{"id": "tansy", "name": "Tansy", "kind": "citizen_b", "gear": "tansy", "at": [12.0, -12.0], "store": "tailor", "lines": {
			"": [["TANSY", "Who made that coat? No, do not tell me. I would have to go and shout at them."]],
			"10": [["TANSY", "I am making something for Orin. He is a forty-four long and two-thirds metal."]]}},
		{"id": "fenn", "name": "Fenn", "kind": "citizen_a", "gear": "clerk", "at": [8.4, -26.0], "lines": {
			"": [["FENN", "I kept his books for ten years. Every loan in the city. All of it goes into one account."], ["FENN", "The name on it is not \"Pawnbroker\". It is a D. Only a D."]],
			"10": [["FENN", "He pays for one grave, up on the hill. Flowers every week. It says \"Mum\"."]]}},
		{"id": "row_a", "name": "Clockmaker", "kind": "citizen_a", "gear": "hood", "at": [-8.0, -11.0], "lines": {
			"": [["CLOCKMAKER", "We used to make clocks that told you the time. Now we make ones that take it."]],
			"end": [["CLOCKMAKER", "First order in years for a clock that only goes \"cuckoo\". I wept."]]}},
		{"id": "row_b", "name": "Gardener", "kind": "citizen_b", "gear": "shawl", "tint": Color(0.75, 0.95, 0.75), "at": [8.6, -7.0], "lines": {
			"": [["GARDENER", "A tree does not know what it owes. That is why I like them."]]}},
	],
}

## First line when you arrive in a town for the first time.
const ARRIVE := {
	"tide": [["ORU", "Another inlander. Are you here to help, or to look at the sea with your mouth open?"], ["MARA", "Help. He is here to help. Dex, close your mouth."]],
	"row": [["MARA", "I can see you. I am the one waving. DEX. THE ONE WAVING."]],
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
