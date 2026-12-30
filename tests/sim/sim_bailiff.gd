extends Node

# Godot 4.7.2: compiling a Clocker subclass before Clocker itself leaves scripts loaded at exit. Load the base first.
const _LOAD_BASE_FIRST := preload("res://enemies/clocker/clocker.gd")
## Bailiff rules. godot --headless --fixed-fps 60 res://tests/sim/sim_bailiff.tscn
var fails := 0
var player: Player
var b: Bailiff

func check(ok: bool, msg: String) -> void:
	print("  ok   " if ok else "  FAIL ", msg)
	if not ok:
		fails += 1

func step(n: int = 1) -> void:
	for i in n:
		await get_tree().physics_frame

func hit(move_id: StringName, dmg: float = 10.0, launch: float = 0.0) -> bool:
	var i := HitInfo.new()
	i.damage = dmg
	i.move_id = move_id
	i.source = player
	i.hitstop_s = 0.0
	i.launch_height = launch
	return b.receive_hit(i)

## Fresh, parked Bailiff facing the player, who stands `dist` in front of him.
func setup(dist: float = 2.0) -> void:
	b.health.heal_full()
	b.guard = Bailiff.GUARD_MAX
	b.velocity = Vector3.ZERO
	b.global_position = Vector3(0, 0.05, 0)
	b.pivot.rotation.y = 0.0   # faces -Z
	b.attack_cooldown = 99.0
	b.change_state(&"circle")
	player.global_position = Vector3(0, 0.05, -dist)
	player.health.heal_full()
	player.change_state(&"idle")

func _ready() -> void:
	var a := (load("res://levels/test/arena_m1.tscn") as PackedScene).instantiate()
	add_child(a)
	await step(5)
	for n in get_tree().get_nodes_in_group("targetable"):
		n.queue_free()
	player = a.get_node("Player")
	player.input.simulated = true
	b = (load("res://enemies/bailiff/bailiff.tscn") as PackedScene).instantiate()
	a.add_child(b)
	await step(5)

	setup()
	await step(2)
	check(not hit(&"ground_1") and b.health.current == b.health.max_health, "front hit is blocked")
	check(b.state_name != &"stagger", "  and he does not stagger")
	setup()
	await step(2)
	check(hit(&"heavy", 40.0) and b.state_name == &"stagger" and b.health.current == b.health.max_health - 40.0, "heavy breaks the guard")
	check(hit(&"launcher", 14.0, 2.6) and b.state_name == &"airborne", "  then he can be launched")
	setup()
	await step(2)
	hit(&"tick", 6.0)
	hit(&"tick", 6.0)
	check(b.state_name != &"stagger", "2 Ticks do not break it")
	hit(&"tick", 6.0)
	check(b.state_name == &"stagger", "a 3-shot Tick burst breaks it")
	setup()
	await step(2)
	b.pivot.rotation.y = PI   # turned away from the player
	check(hit(&"ground_1", 12.0) and b.health.current == b.health.max_health - 12.0, "a hit from behind damages him")

	for d in [3.0, 4.5]:
		setup(d)
		await step(2)
		b.change_state(&"windup", {"move": b.data.lunge})
		await step(80)
		var lost := 100.0 - player.health.current
		if d < 3.5:
			check(lost == 13.0, "slam ring hurts at %.1f m (lost %d)" % [d, lost])
		else:
			check(lost == 0.0, "slam ring misses at %.1f m (lost %d)" % [d, lost])
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
