extends Node3D
## Night Market hub (Draft 3). Scene wiring only in H4: level, lights, rain, camera, player.
## No enemies, no Seconds drain, no lock-on / Overclock / Tick here (player.hub_mode).
const LIGHT_COLORS := {"cyan": Color(0.0, 0.85, 1.0), "magenta": Color(1.0, 0.15, 0.7),
	"amber": Color(1.0, 0.6, 0.2), "green": Color(0.3, 1.0, 0.4), "purple": Color(0.62, 0.3, 1.0)}
var level: Node3D
var player: Player
var rig: CameraRig

func _ready() -> void:
	level = $Level
	player = $Player
	rig = $CameraRig
	CameraRig.setup_level_layers(level)
	CameraRig.setup_level_fade(level)
	_make_lights()
	var sp := level.get_node("spawn_player") as Node3D
	player.global_position = sp.global_position + Vector3(0, 0.05, 0)
	player.spawn_transform = player.global_transform
	player.hub_mode = true
	rig.target = player
	rig.global_position = player.global_position + Vector3(0, rig.pivot_height, 0)
	GameState.set_state(&"hub")

## One OmniLight3D per light_<colour>_NN marker: colour from the name, energy 2.5, range 11, no shadows.
func _make_lights() -> void:
	for n in level.get_children():
		if not String(n.name).begins_with("light_"):
			continue
		var parts := String(n.name).split("_")
		var col: Color = LIGHT_COLORS.get(parts[1], Color.WHITE)
		var l := OmniLight3D.new()
		l.name = "Omni_" + String(n.name)
		l.light_color = col
		l.light_energy = 2.5
		l.omni_range = 11.0
		l.shadow_enabled = false
		level.add_child(l)
		l.global_position = (n as Node3D).global_position
