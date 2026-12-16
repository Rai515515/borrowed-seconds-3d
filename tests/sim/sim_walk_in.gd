extends Node
## Walk-in sim (Playtest 1, bug 1): the player WALKS (simulated stick, no teleport) from spawn_player into Arena 1.
## The arena must start (gates close, wave spawns) within 6 s. Run: godot --headless --fixed-fps 60 res://tests/sim/sim_walk_in.tscn
var fails := 0
func check(ok: bool, msg: String) -> void:
	print("  ok   " if ok else "  FAIL ", msg)
	if not ok: fails += 1
func _ready() -> void:
	var m := (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	var mc := m.get_node("MissionController") as MissionController
	var p := m.get_node("Player") as Player
	for i in 30: await get_tree().physics_frame
	p.input.simulated = true
	var started := false
	for i in 360:
		var goal := (mc.level.get_node("arena_01_zone") as Node3D).global_position
		var d := goal - p.global_position
		d.y = 0
		var local := d.normalized().rotated(Vector3.UP, -p.camera_yaw())
		p.input.sim_move = Vector2(local.x, local.z) if d.length() > 1.0 else Vector2.ZERO
		await get_tree().physics_frame
		if mc.state == &"arena":
			started = true
			break
	check(started, "walking into arena_01_zone starts Arena 1 (state %s, player z %.1f)" % [mc.state, p.global_position.z])
	check(not mc.is_gate_open(1), "gate_01 closed behind the player")
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
