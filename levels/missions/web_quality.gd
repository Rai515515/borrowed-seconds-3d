extends Node
## Browser-twin settings. The node is only added to the twin's mission scene (tools/web/make_web_twin.sh)
## and removes itself unless running on the web or the Compatibility renderer.
const LIGHT_FADE_BEGIN := 22.0

func _ready() -> void:
	if not (OS.has_feature("web") or RenderingServer.get_current_rendering_method() == "gl_compatibility"):
		queue_free()
		return
	var root := get_parent()
	var mc := root.get_node("MissionController") as MissionController
	Orb.cap = 6
	HitSpark.max_alive = 100
	HitSpark.amount_scale = 0.5
	mc.spawner.waves.max_alive = mini(mc.spawner.waves.max_alive, 6)
	# no reflection probes (also drop them from zone streaming, which would otherwise keep a handle on them)
	for zone in mc._zone_nodes:
		for i in range(zone.size() - 1, -1, -1):
			if zone[i] is ReflectionProbe:
				zone.remove_at(i)
	for p in root.find_children("*", "ReflectionProbe", true, false):
		p.queue_free()
	for n in root.find_children("*", "Light3D", true, false):
		if n is OmniLight3D or n is SpotLight3D:
			var l := n as Light3D
			l.shadow_enabled = false
			l.distance_fade_enabled = true
			l.distance_fade_begin = LIGHT_FADE_BEGIN
			l.distance_fade_length = 6.0
	var rain := root.get_node_or_null("CameraRig/Arm/Camera/Rain1") as Node3D
	if rain != null:
		rain.visible = false
	if OS.get_environment("WEBQ_NOGLOW") != "":
		(root.get_node("WorldEnvironment") as WorldEnvironment).environment.glow_enabled = false
	_warm_up()

## Draw one of every enemy, pickup and effect behind a loading cover, so shaders compile before the first fight.
func _warm_up() -> void:
	var cover := CanvasLayer.new()
	cover.layer = 90
	var rect := ColorRect.new()
	rect.color = Color(0.01, 0.01, 0.03)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.add_child(rect)
	var label := Label.new()
	label.text = "LOADING..."
	label.set_anchors_preset(Control.PRESET_CENTER)
	cover.add_child(label)
	add_child(cover)
	await get_tree().process_frame
	await get_tree().process_frame
	var cam := get_viewport().get_camera_3d()
	var at := cam.global_position - cam.global_basis.z * 6.0 - Vector3(0, 1.0, 0)
	var stage := Node3D.new()
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	get_parent().add_child(stage)
	var paths: Array = MissionWaves.SCENES.values()
	paths.append_array(["res://enemies/courier/courier.tscn", "res://enemies/collector/collector.tscn"])
	var i := 0
	for path in paths:
		var e := (load(path) as PackedScene).instantiate() as Node3D
		stage.add_child(e)
		e.global_position = at + Vector3((i - 3) * 0.8, 0, 0)
		i += 1
	for kind in Pickup.KINDS:
		Pickup.spawn(stage, at, kind)
	HitSpark.spawn(stage, at)
	FloorMark.circle(stage, at, 1.0, Color.RED, 1.0)
	FloorMark.sector(stage, at, 0.0, 2.0, 0.0, 1.0, Color.RED, 1.0)
	FloorMark.line(stage, at, Vector3.FORWARD, 3.0, 0.5, Color.RED, 1.0)
	Orb.spawn(stage, at + Vector3(0, 1, 0), Vector3.FORWARD, load("res://data/enemies/pinger_orb.tres"), null)
	PopText.spawn(stage, at + Vector3(0, 2, 0), "warm up", Color.WHITE)
	for f in 3:
		await get_tree().process_frame
	stage.queue_free()
	cover.queue_free()
