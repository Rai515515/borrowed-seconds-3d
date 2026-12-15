extends Node
## Dev helper: godot --path . res://tools/shot/shot.tscn  -> saves PNGs to build/shots/ (needs a window, not headless).
var frame := 0
var arena: Node
var player: Player

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/shots")
	arena = (load("res://levels/test/arena_m1.tscn") as PackedScene).instantiate()
	add_child(arena)
	await get_tree().physics_frame
	player = arena.get_node("Player")
	player.input.simulated = true
	for c in arena.get_children():
		if c is Dummy:
			c.auto_swing = false
	var d: Dummy = arena.get_node("Dummy1")
	d.global_position = Vector3(0, 0.05, 3.5)
	player.input.tap(&"lock_on")

func _physics_process(_d: float) -> void:
	frame += 1
	if frame == 40:
		_save("1_lock_idle")
	if frame == 41:
		player.input.sim_move = Vector2(0, 1)
		player.input.press(&"attack")
	if frame == 44:
		player.input.sim_move = Vector2.ZERO
	if frame == 52:
		_save("2_launcher")
	if frame == 75:
		_save("3_air")
	if frame == 78:
		player.input.release(&"attack")
		player.input.tap(&"attack")
	if frame == 100:
		_save("4_airstring")
		get_tree().quit()

func _save(n: String) -> void:
	get_viewport().get_texture().get_image().save_png("res://build/shots/%s.png" % n)
