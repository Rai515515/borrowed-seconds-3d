extends Node
## Held Attack shows the Heavy's wind-up pose before the Heavy starts; a tap never does.
## godot --headless --fixed-fps 60 res://tests/sim/sim_heavy_windup.tscn
var fails := 0
func check(ok: bool, msg: String) -> void:
	print("  ok   " if ok else "  FAIL ", msg)
	if not ok: fails += 1
func step(n: int = 1) -> void:
	for i in n: await get_tree().physics_frame
func _ready() -> void:
	var a := (load("res://levels/test/arena_m1.tscn") as PackedScene).instantiate()
	add_child(a)
	await step(5)
	for n in get_tree().get_nodes_in_group("targetable"):
		n.queue_free()
	var p := a.get_node("Player") as Player
	p.input.simulated = true
	await step(30)
	var heavy_clip := String(p.visual._key(p.moves[&"heavy"].animation))
	p.input.press(&"attack")
	var posed := 0
	var became_heavy := false
	for i in 60:
		await step()
		if p.state_name == &"attack" and p.current_move_id == &"ground_1" and String(p.visual.anim.current_animation) == heavy_clip:
			posed += 1
		if p.current_move_id == &"heavy":
			became_heavy = true
	check(posed >= 5, "held: wind-up pose visible for %d frames before the Heavy" % posed)
	check(became_heavy, "held: the Heavy still comes out")
	p.input.release(&"attack")
	await step(90)
	p.last_move = null
	p.input.press(&"attack")
	await step(4)
	p.input.release(&"attack")
	var wrong := false
	for i in 40:
		await step()
		wrong = wrong or String(p.visual.anim.current_animation) == heavy_clip
	check(not wrong, "tap: no Heavy pose")
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
