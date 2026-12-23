extends Node
## Dev helper (needs a window): Debtor pictures under the real Mission 1 lights.
##   SHOT_PREFIX=new xvfb-run -a godot --rendering-method gl_compatibility --rendering-driver opengl3 --fixed-fps 60 res://tools/shot/shot_debtor.tscn
## Saves docs/screens/draft3/debtor_<prefix>_{game,front,back,side,jog,swing}.png
var player: Player
var cam: Camera3D
var frame := 0
var prefix := "new"

func _ready() -> void:
	if OS.get_environment("SHOT_PREFIX") != "":
		prefix = OS.get_environment("SHOT_PREFIX")
	DirAccess.make_dir_recursive_absolute("res://docs/screens/draft3")
	var m: Node = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	player = m.get_node("Player")
	player.input.simulated = true
	(m.get_node("Hud") as CanvasLayer).visible = false
	cam = Camera3D.new()
	cam.fov = 40.0
	add_child(cam)

func _aim(offset: Vector3) -> void:
	var target := player.global_position + Vector3(0, 0.95, 0)
	cam.global_position = target + offset.rotated(Vector3.UP, player.get_node("Pivot").global_rotation.y)
	cam.look_at(target)
	cam.make_current()

func _physics_process(_d: float) -> void:
	frame += 1
	match frame:
		120: _save("game")
		121: _aim(Vector3(0.6, 0.2, -3.2))   # front (game forward is -Z)
		130: _save("front")
		131: _aim(Vector3(0.6, 0.2, 3.2))
		140: _save("back")
		141: _aim(Vector3(3.2, 0.2, 0.0))
		150: _save("side")
		151: player.input.sim_move = Vector2(0, -1)
		185:
			_aim(Vector3(3.0, 0.3, 1.0))
		187: _save("jog")
		188:
			player.input.sim_move = Vector2.ZERO
		230:
			player.input.press(&"attack")
		232: player.input.release(&"attack")
		238: _aim(Vector3(2.2, 0.3, -2.4))
		240: _save("swing")
		245: get_tree().quit()

func _save(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://docs/screens/draft3/debtor_%s_%s.png" % [prefix, n])
