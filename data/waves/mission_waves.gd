class_name MissionWaves
extends Resource
## Waves per arena: arenas[i] = Array of waves, each a PackedStringArray of enemy type ids.
const SCENES := {
	"clocker": "res://enemies/clocker/clocker.tscn", "rusher": "res://enemies/clocker/rusher.tscn",
	"winder": "res://enemies/clocker/winder.tscn", "bailiff": "res://enemies/bailiff/bailiff.tscn",
	"pinger": "res://enemies/pinger/pinger.tscn"}
@export var max_alive: int = 8
@export var arenas: Array = []
@export var hp_mult: float = 1.0           # tougher copies of the same enemies in later missions
@export var dmg_mult: float = 1.0          # and they hit harder
## Alley ambushes: [metres forward that trigger it, [[type, x, y forward], ...]] (order-book axes).
@export var ambushes: Array = []
## "Hold the court": this arena is a timer instead of waves.
@export var hold_arena: int = 1
@export var hold_s: float = 60.0
@export var hold_alive: int = 3
@export var hold_mix: PackedStringArray = PackedStringArray(["clocker", "clocker", "rusher", "winder"])
@export var hold_elite: String = "bailiff"
@export var hold_elite_at: float = 20.0

func wave_count(arena: int) -> int:
	return (arenas[arena] as Array).size() if arena >= 0 and arena < arenas.size() else 0

func types_in(arena: int, wave: int) -> PackedStringArray:
	return (arenas[arena] as Array)[wave]

func enemies_in(arena: int, wave: int) -> int:
	return types_in(arena, wave).size()
