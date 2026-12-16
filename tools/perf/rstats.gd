extends Node
## Draw-call / primitive budget per view. env LOOK=v2. Prints RSTAT lines.
const VIEWS := [["arena1", Vector3(9.5, 4.2, 4.0), Vector3(-3, 1.0, -10)], ["arena2", Vector3(-9, 3.4, -31.5), Vector3(5, 1.2, -45)],
	["arena3", Vector3(0, 3.2, -63.0), Vector3(0, 4.0, -88)], ["play", Vector3(0, 3.0, 4.5), Vector3(0, 1.0, -6)]]
var m: Node
var cam: Camera3D
var f := 0
var i := 0
var t0 := 0
func _ready() -> void:
	m = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	if OS.get_environment("LOOK") == "v2" and not m.has_node("NightLook"):
		load("res://tools/perf/look_v2_recipe.gd").new().apply(m)
	cam = Camera3D.new(); add_child(cam); cam.current = true; cam.fov = 65
func _process(_d: float) -> void:
	f += 1
	if i >= VIEWS.size():
		get_tree().quit(); return
	var v = VIEWS[i]
	cam.global_position = v[1]; cam.look_at(v[2])
	if OS.get_environment("ZONECULL") == "1" and f == 1:
		_cull(v[1])
	if f == 20: t0 = Time.get_ticks_usec()
	if f == 50:
		var ms = (Time.get_ticks_usec() - t0) / 30000.0
		print("RSTAT %s draws=%d objs=%d prims=%d ms_per_frame_cpu_raster=%.1f" % [v[0],
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), ms])
		i += 1; f = 0

func _cull(p: Vector3) -> void:
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.get_parent() != null and String(mi.get_parent().name).begins_with("Player"): continue
		if mi.mesh == null: continue
		var c := mi.global_transform * mi.get_aabb().get_center()
		var big := mi.get_aabb().size.length() > 12.0
		if big and not String(mi.name).begins_with("sky"):
			mi.visible = abs(c.z - p.z) < 30.0
