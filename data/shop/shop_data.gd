class_name ShopData
extends RefCounted
## "Pawn & Seconds" catalogue and the mission rank formula (docs/ENEMIES_BOSS_PROGRESSION.md §3).
const ATTRIBUTES := {
	"vitality": {"name": "Vitality", "effect": "Max HP 125 / 150 / 200", "prices": [200, 400, 700], "values": [100, 125, 150, 200]},
	"reserve": {"name": "Reserve", "effect": "Max Seconds 12 / 14 / 16", "prices": [250, 450, 750], "values": [10, 12, 14, 16]},
	"edge": {"name": "Edge", "effect": "Sword damage +10 / 20 / 30 %", "prices": [250, 500, 800], "values": [1.0, 1.10, 1.20, 1.30]},
	"tickmag": {"name": "Tick Mag", "effect": "8 / 10 / 12 full-power pulses, +10 % damage each", "prices": [150, 300, 500], "values": [6, 8, 10, 12]},
	"weight": {"name": "Weight", "effect": "Gauntlet damage +12 / 24 / 36 %", "prices": [300, 550, 850], "values": [1.0, 1.12, 1.24, 1.36]},
	"mend": {"name": "Steady Hands", "effect": "HEAL gives back 25 / 50 / 75 % more", "prices": [200, 400, 650], "values": [1.0, 1.25, 1.5, 1.75]},
	"credit": {"name": "Credit Line", "effect": "Debt cap 12 / 14 / 16", "prices": [200, 400, 600], "values": [10, 12, 14, 16]},
}
const MOVES := {
	"rewind_step": {"name": "Rewind Step", "input": "Shift in the air", "touch_input": "Dodge in the air", "effect": "Air dodge, once per jump", "price": 300},
	"second_hand": {"name": "Second Hand", "input": "Hold J after a string", "touch_input": "Hold ATTACK after a string", "effect": "Spin slash all round, costs 1 Second", "price": 400},
	"round_trip": {"name": "Round Trip", "input": "J as a stinger ends", "touch_input": "ATTACK as a stinger ends", "effect": "Back-flip slash that launches", "price": 450},
	"collect_call": {"name": "Collect Call", "input": "Hold K while locked on", "touch_input": "Hold GUN while locked on", "effect": "Tether: yank them in (or you to them)", "price": 500},
	"overtime": {"name": "Overtime", "input": "J while Overclocking, locked on", "touch_input": "ATTACK while borrowing, locked on", "effect": "Flurry finisher, costs 4 Seconds", "price": 700},
}
const CONSUMABLES := {
	"battery": {"name": "Spare Battery", "effect": "Next run: one instant Tick refill", "price": 80},
	"patch": {"name": "Patch Kit", "effect": "Next run: +40 HP once when low", "price": 120},
	"broth": {"name": "Ito's Broth", "effect": "Next run: +25 max HP", "price": 90},
	"skewer": {"name": "Eel Skewer", "effect": "Next run: +12 % damage, sword and fists", "price": 130},
	"tea": {"name": "Row Tea", "effect": "Next run: +4 max Seconds", "price": 110},
	"charm": {"name": "Lucky Bolt", "effect": "Next run: +25 % Chips", "price": 150},
	"coffee": {"name": "Cold Coffee", "effect": "Next run: 5 s of free Overclock at the start", "price": 100},
}
## Coat colours from the tailor: looks only.
const COATS := {
	"coat_ink": {"name": "Ink", "effect": "Black, for people who mean it", "price": 300, "tint": Color(0.42, 0.42, 0.52)},
	"coat_tide": {"name": "Low Tide", "effect": "Harbour green", "price": 300, "tint": Color(0.55, 1.0, 0.85)},
	"coat_rust": {"name": "Rust", "effect": "The old Collector's colour. Orin does not mind", "price": 400, "tint": Color(1.15, 0.62, 0.45)},
	"coat_gold": {"name": "Brass", "effect": "Loud", "price": 700, "tint": Color(1.35, 1.1, 0.55)},
}
## Who sells what. A stall lists ids from the tables above; "tabs" shows the three classic tabs.
const STORES := {
	"pawn": {"name": "PAWN & SECONDS", "tabs": true},
	"noodles": {"name": "ITO'S NOODLES", "items": ["broth", "patch", "coffee"]},
	"gunsmith": {"name": "MARROW'S GUNS", "items": ["tickmag", "collect_call", "battery", "charm"]},
	"galley": {"name": "THE GALLEY", "items": ["skewer", "broth", "patch"]},
	"tailor": {"name": "TANSY'S COATS", "items": ["coat_ink", "coat_tide", "coat_rust", "coat_gold"]},
	"workshop": {"name": "ILSE'S WORKSHOP", "items": ["weight", "mend", "edge", "reserve", "tea"]},
}
const RANK_BONUS := {"D": 0, "C": 50, "B": 100, "A": 200, "S": 350, "SS": 450, "SSS": 600}
## Shown in the classic shop tabs (the rest is sold elsewhere).
const PAWN_ATTRIBUTES := ["vitality", "reserve", "edge", "tickmag", "credit"]
const PAWN_ITEMS := ["battery", "patch", "coffee"]
const COURIER_BONUS := 100
const INTEREST_PER_SECOND := 0.10

## Mission grade from clear time (s), best style rank index (0..6), damage taken, Debt left and falls.
static func grade(time_s: float, style_index: int, damage: float, debt_left: float, deaths: int = 0) -> String:
	var score := 0.0
	score += 35.0 if time_s <= 480.0 else (25.0 if time_s <= 660.0 else (15.0 if time_s <= 900.0 else 5.0))
	score += style_index * 6.0
	score += 20.0 if damage <= 120.0 else (14.0 if damage <= 250.0 else (8.0 if damage <= 400.0 else 2.0))
	score += 9.0 if debt_left < 0.5 else (5.0 if debt_left <= 3.0 else 0.0)
	score -= 7.0 * deaths   # falling is a free full heal otherwise
	for pair in [["SSS", 97.0], ["SS", 90.0], ["S", 82.0], ["A", 66.0], ["B", 48.0], ["C", 30.0]]:
		if score >= pair[1]:
			return pair[0]
	return "D"

## Chips paid for a mission: kills/courier + rank bonus, minus 10 % per Debt second.
static func payout(earned: int, rank_letter: String, debt_left: float) -> Dictionary:
	var gross: int = earned + RANK_BONUS[rank_letter]
	var interest := int(round(gross * minf(ceilf(debt_left - 0.01) * INTEREST_PER_SECOND, 1.0))) if debt_left > 0.01 else 0
	return {"gross": gross, "interest": interest, "total": gross - interest}
