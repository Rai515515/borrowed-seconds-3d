extends Node
## Style ranks D..SSS with variety rule. TODO: M1.
signal rank_changed(rank: String)
const RANKS: Array[String] = ["D", "C", "B", "A", "S", "SS", "SSS"]
const THRESHOLDS: Array[int] = [0, 100, 250, 450, 700, 1000, 1400]
var points: float = 0.0
