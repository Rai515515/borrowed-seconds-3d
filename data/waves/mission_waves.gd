class_name MissionWaves
extends Resource
## Waves per arena: arenas[i] = Array of waves, each a PackedStringArray of enemy type ids.
const SCENES := {
	"clocker": "res://enemies/clocker/clocker.tscn", "rusher": "res://enemies/clocker/rusher.tscn",
	"winder": "res://enemies/clocker/winder.tscn", "bailiff": "res://enemies/bailiff/bailiff.tscn",
	"pinger": "res://enemies/pinger/pinger.tscn"}
@export var max_alive: int = 8
@export var arenas: Array = []

func wave_count(arena: int) -> int:
	return (arenas[arena] as Array).size() if arena >= 0 and arena < arenas.size() else 0

func types_in(arena: int, wave: int) -> PackedStringArray:
	return (arenas[arena] as Array)[wave]

func enemies_in(arena: int, wave: int) -> int:
	return types_in(arena, wave).size()
