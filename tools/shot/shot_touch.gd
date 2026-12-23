extends Node
## Dev helper (needs a window): touch layer pictures at 16:9 and 20:9, hub and fight.
##   SHAPE=1600 SCENE=hub xvfb-run -a -s "-screen 0 1600x720x24" godot --rendering-method gl_compatibility \
##     --rendering-driver opengl3 --fixed-fps 60 res://tools/shot/shot_touch.tscn
const TC := preload("res://ui/touch/touch_controls.gd")
var frame := 0
var m: Node
var player: Player
var scene := "fight"
var w := 1280

func _ready() -> void:
	TC.force = true
	TC.dpi_override = 270.0
	if OS.get_environment("SCENE") != "":
		scene = OS.get_environment("SCENE")
	if OS.get_environment("SHAPE") != "":
		w = int(OS.get_environment("SHAPE"))
	get_window().size = Vector2i(w, 720)
	DirAccess.make_dir_recursive_absolute("res://docs/screens/draft3/touch2")
	m = (load("res://levels/hub/hub.tscn" if scene == "hub" else "res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	player = m.find_child("Player", true, false) as Player
	player.input.simulated = true

func _physics_process(_d: float) -> void:
	frame += 1
	if scene == "fight":
		if frame == 20:
			var mc := m.get_node("MissionController") as MissionController
			player.global_position = (mc.level.get_node("arena_01_zone") as Node3D).global_position + Vector3(0, 0.1, 5)
		if frame == 220:
			player.health.current = 60.0
	elif frame == 20:
		# stand at the shop counter so the Interact pill shows
		player.global_position = (m.find_child("shop_counter", true, false) as Node3D).global_position * Vector3(1, 0, 1) + Vector3(0, 0.1, 1.2)
		player.facing = Vector3(0, 0, -1)
	if frame == 240:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://docs/screens/draft3/touch2/%s_%s.png" % [scene, "20x9" if w == 1600 else "16x9"])
		get_tree().quit()
