extends Node
## Global signal bus.
signal hit_landed(attacker: Node, target: Node, damage: float)
signal enemy_died(enemy: Node)
signal player_died
signal perfect_dodge
signal camera_shake_requested(strength: float, duration: float)
signal style_rank_changed(rank: String)
signal guard_broken(enemy: Node)
signal orb_returned
signal courier_caught
signal seconds_changed(seconds: float, debt: float)
