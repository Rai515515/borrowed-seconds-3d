extends Node
## Pictures of the Batch 2 props in Mission 1 (needs a window). Saves to $SHOT_OUT.
var out := OS.get_environment("SHOT_OUT")

func wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func save(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])

func _ready() -> void:
	seed(7)
	var m: Node = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	var mc: MissionController = m.get_node("MissionController")
	var p: Player = m.get_node("Player")
	p.input.simulated = true
	await wait(10)
	mc.next_arena = 9
	p.global_position = Vector3(-3, 0.05, -4)
	mc.loot._on_arena_started(0)
	var i := 0
	for k in Pickup.KINDS:
		Pickup.spawn(self, Vector3(-6.4 + i * 1.7, 0, -8.6), k)
		i += 1
	await wait(40)
	await save("props")
	p.global_position = Vector3(0, 0.05, -20)
	mc.story._spawn_courier()
	mc.story.courier.global_position = Vector3(0, 0.05, -26)
	await wait(30)
	await save("courier")
	get_tree().quit()
