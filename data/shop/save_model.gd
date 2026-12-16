class_name SaveModel
extends RefCounted
## What is saved between missions, and the buying rules (pure: unit-tested).
var chips: int = 0
var levels: Dictionary = {}       # attribute id -> 0..3
var moves: Dictionary = {}        # move id -> true
var items: Dictionary = {}        # consumable id -> 0/1 carried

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

func to_dict() -> Dictionary:
	return {"chips": chips, "levels": levels, "moves": moves, "items": items}

func from_dict(d: Dictionary) -> void:
	chips = int(d.get("chips", 0))
	levels = d.get("levels", {})
	moves = d.get("moves", {})
	items = d.get("items", {})
