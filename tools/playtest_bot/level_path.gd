class_name LevelPath
extends RefCounted
## Walk paths through a whole mission level with every gate open (dev tool: bot + sim_missions). Uses its own
## navigation map, so the game's own navmesh (baked with the gates shut) is not touched.
var map: RID
var region: RID

static func build(mc: MissionController) -> LevelPath:
	var lp := LevelPath.new()
	var skip: Array[CollisionShape3D] = []
	var holes: Array[Node] = []
	holes.append_array(mc.gates.values())
	holes.append_array(mc.pieces.targets)
	for h in holes:
		for c in h.find_children("*", "CollisionShape3D", true, false):
			if not (c as CollisionShape3D).disabled:
				(c as CollisionShape3D).disabled = true
				skip.append(c)
	var nm := (mc.nav_region.navigation_mesh as NavigationMesh).duplicate() as NavigationMesh
	nm.clear()
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, src, mc.level)
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	for c in skip:
		c.disabled = false
	lp.map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(lp.map, nm.cell_size)
	NavigationServer3D.map_set_cell_height(lp.map, nm.cell_height)
	NavigationServer3D.map_set_use_async_iterations(lp.map, false)
	NavigationServer3D.map_set_active(lp.map, true)
	lp.region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_use_async_iterations(lp.region, false)
	NavigationServer3D.region_set_map(lp.region, lp.map)
	NavigationServer3D.region_set_navigation_mesh(lp.region, nm)
	NavigationServer3D.map_force_update(lp.map)
	return lp

func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	return NavigationServer3D.map_get_path(map, from, to, true)

## Does a walkable path from `from` end at `to` (within 1.5 m)?
func reaches(from: Vector3, to: Vector3, slack: float = 1.5) -> bool:
	var p := path(from, to)
	return not p.is_empty() and p[p.size() - 1].distance_to(to) <= slack

func free_rids() -> void:
	NavigationServer3D.free_rid(region)
	NavigationServer3D.free_rid(map)
