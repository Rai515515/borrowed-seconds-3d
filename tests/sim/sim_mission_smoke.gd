extends Node
## (a) mission_01 smoke: loads, runs 300 frames, nodes the level needs exist, nav mesh baked and usable.
## Run: godot --headless --fixed-fps 60 res://tests/sim/sim_mission_smoke.tscn   (errors are also caught by run_tests.sh's grep)
var fails := 0

func check(ok: bool, msg: String) -> void:
	if ok:
		print("  ok   ", msg)
	else:
		fails += 1
		print("  FAIL ", msg)

func _ready() -> void:
	var m: Node = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	for i in 300:
		await get_tree().physics_frame
	var lvl: Node3D = m.get_node("NavRegion/Level")
	for z in ["zone_start", "zone_a1", "zone_alley1", "zone_a2", "zone_alley2", "zone_a3", "zone_sky"]:
		check(lvl.get_node_or_null(z) is MeshInstance3D, "mesh %s" % z)
	for i in range(1, 6):
		var g := lvl.get_node_or_null("gate_%02d" % i)
		check(g is MeshInstance3D and g.get_child_count() > 0 and g.get_child(0) is StaticBody3D, "gate_%02d with its own StaticBody3D" % i)
	for i in range(1, 4):
		check(lvl.get_node_or_null("arena_%02d_zone" % i) is Node3D, "arena_%02d_zone marker" % i)
	var spawns := lvl.find_children("spawn_a*", "Node3D", true, false)
	check(spawns.size() >= 21, "enemy spawn markers >= 21 (got %d)" % spawns.size())
	check(lvl.get_node_or_null("mission_end") != null, "mission_end marker")
	check(lvl.get_node_or_null("spawn_player") != null, "spawn_player marker")
	var statics := 0
	for c in lvl.get_children():
		if c is StaticBody3D and c.get_child_count() > 0:
			statics += 1
	check(statics >= 6, "zone collision StaticBody3D built from -colonly nodes (%d)" % statics)
	var mc: MissionController = m.get_node("MissionController")
	check(mc.nav_bake_ms >= 0, "navigation mesh baked at load (%d ms)" % mc.nav_bake_ms)
	var nm: NavigationMesh = (m.get_node("NavRegion") as NavigationRegion3D).navigation_mesh
	check(nm.get_polygon_count() > 50, "navmesh has polygons (%d)" % nm.get_polygon_count())
	var map := (m.get_node("NavRegion") as NavigationRegion3D).get_navigation_map()
	var p := NavigationServer3D.map_get_path(map, Vector3(0, 0, 3), Vector3(0, 0, -12), true)
	check(p.size() >= 2, "a path exists across arena 1 (%d points)" % p.size())
	var p2 := NavigationServer3D.map_get_path(map, Vector3(-8, 0, -46), Vector3(9, 1.5, -44), true)
	check(p2.size() >= 2 and p2[p2.size() - 1].distance_to(Vector3(9, 1.5, -44)) < 1.2, "path from arena 2 floor up onto the deck (ends %s)" % (str(p2[p2.size() - 1]) if p2.size() > 0 else "none"))
	var pl: Player = m.get_node("Player")
	check(pl.global_position.distance_to(lvl.get_node("spawn_player").global_position) < 0.5, "player placed at spawn_player (now %s, on floor %s)" % [pl.global_position, pl.is_on_floor()])
	check(is_equal_approx(StyleMeter.points, 0.0), "style meter starts at 0")
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
