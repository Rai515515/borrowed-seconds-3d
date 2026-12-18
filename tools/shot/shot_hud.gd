extends Node
## HUD stress screenshot: godot --path . res://tools/shot/shot_hud.tscn (needs a window)
## -> docs/screens/draft3/hud_stress.png  (every banner slot + 2 power-ups + pops + subtitle at once)
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://docs/screens/draft3")
	var m: Node = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	for i in 30:
		await get_tree().physics_frame
	var hud: Hud = m.get_node("Hud")
	hud.debug_stress()
	for i in 8:
		await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://docs/screens/draft3/hud_stress.png")
	print("shot hud_stress")
	get_tree().quit()
