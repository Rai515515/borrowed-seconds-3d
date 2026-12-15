extends Node
## Dev helper (needs a window): godot --path . res://tools/shot/shot_mission.tscn
## Teleports through Mission 1 and saves one screenshot per arena + start + a Debtor mid-swing to build/shots/.
var m: Node
var mc: MissionController
var player: Player
var frame := 0

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	m = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	mc = m.get_node("MissionController")
	player = m.get_node("Player")

func _zone(i: int) -> Vector3:
	return (mc.level.get_node("arena_%02d_zone" % (i + 1)) as Node3D).global_position

func _physics_process(_d: float) -> void:
	frame += 1
	match frame:
		90: _save("m_start")
		91: player.global_position = _zone(0) + Vector3(0, 0.1, 6)
		260: _save("m_arena1")
		261:
			(m.get_node("WaveSpawner") as WaveSpawner).debug_kill_all()
			mc.state = &"between"
			mc.next_arena = 1
			player.global_position = _zone(1) + Vector3(0, 0.1, 5)
		420: _save("m_arena2")
		421:
			(m.get_node("WaveSpawner") as WaveSpawner).debug_kill_all()
			mc.state = &"between"
			mc.next_arena = 2
			player.global_position = _zone(2) + Vector3(0, 0.1, 6)
		600: _save("m_arena3")
		601:
			player.input.simulated = true
			player.input.tap(&"lock_on")
		640:
			player.input.press(&"attack")
		652: _save("m_swing")
		700:
			get_tree().quit()

func _save(n: String) -> void:
	get_viewport().get_texture().get_image().save_png("res://build/shots/%s.png" % n)
