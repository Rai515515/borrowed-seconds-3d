extends Node

func _ready() -> void:
	var m := (load("res://levels/missions/mission_10.tscn") as PackedScene).instantiate()
	add_child(m)
	for i in 5:
		await get_tree().physics_frame
	var mc := m.get_node("MissionController") as MissionController
	var player := m.get_node("Player") as Player
	player.input.simulated = true
	mc.story._spawn_boss()
	var boss := mc.story.boss
	var zone := mc.level.get_node("arena_%02d_zone" % mc.arena_count) as Node3D
	boss.summon_requested.emit(["ticker", "ticker", "ticker"])
	var ok := mc.story.minions.size() == 3
	for enemy in mc.story.minions:
		var p: Vector3 = enemy.global_position
		ok = ok and absf(p.x - boss.centre.x) < zone.scale.x and absf(p.z - boss.centre.z) < zone.scale.z
		var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP, p - Vector3.UP * 2.0, CombatConsts.L_WORLD)
		ok = ok and not mc.level.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	for i in 90:
		await get_tree().physics_frame
	for enemy in mc.story.minions:
		ok = ok and enemy.global_position.y >= boss.centre.y - 0.25
	m.queue_free()
	for i in 4:
		await get_tree().process_frame
	print("SIM PASS" if ok else "SIM FAIL: Foreman summoned off floor")
	get_tree().quit(0 if ok else 1)
