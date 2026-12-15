extends Node
## Global signal bus. TODO: add signals as systems need them.
signal hit_landed(attacker: Node, target: Node, damage: float)
signal enemy_died(enemy: Node)
signal player_died
signal style_rank_changed(rank: String)
signal seconds_changed(seconds: float, debt: float)
