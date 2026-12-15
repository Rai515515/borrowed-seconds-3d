class_name MissionWaves
extends Resource
## Waves per arena: arenas[i] = PackedInt32Array of enemy counts, one entry per wave.
@export var max_alive: int = 8
@export var arenas: Array = []

func wave_count(arena: int) -> int:
	return (arenas[arena] as PackedInt32Array).size() if arena >= 0 and arena < arenas.size() else 0

func enemies_in(arena: int, wave: int) -> int:
	return (arenas[arena] as PackedInt32Array)[wave]
