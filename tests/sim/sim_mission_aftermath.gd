extends Node
## What a player with a screen gets, which the fast (headless) cue mode hides:
## 1. waves do not advance while the game is paused;
## 2. standing on the exit when the boss falls does not start the ending before (or underneath) the conversation.
## Run: godot --headless --fixed-fps 60 res://tests/sim/sim_mission_aftermath.tscn
var fails := 0
var m: Node
var mc: MissionController
var player: Player

func check(ok: bool, msg: String) -> void:
	if not ok:
		fails += 1
		print("  FAIL ", msg)

func talk_open() -> TalkScene:
	var t := get_tree().get_first_node_in_group("talk_scene") as TalkScene
	return t if t != null and not t.done else null

func console_open() -> bool:
	return mc.get_children().any(func(c: Node) -> bool: return c is RootConsole)

func step(n: int = 1, skip: bool = true) -> void:
	for i in n:
		await get_tree().physics_frame
		if skip and talk_open() != null:
			talk_open().skip()

func wait_until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await step()
	return cond.call()

func load_mission(path: String) -> void:
	if m != null:
		m.queue_free()
		await step(3)
	get_tree().paused = false
	m = (load(path) as PackedScene).instantiate()
	add_child(m)
	await step(5)
	mc = m.get_node("MissionController")
	player = m.get_node("Player")
	player.input.simulated = true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	TalkScene.fast = false
	seed(3)
	Save.reset()
	await paused_waves()
	await exit_during_aftermath()
	get_tree().paused = false
	Save.reset()
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)

func paused_waves() -> void:
	await load_mission("res://levels/missions/mission_02.tscn")
	m.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.global_position = mc.zones[0].global_position - Vector3(0, 1.4, 0)
	check(await wait_until(func() -> bool: return mc.spawner.running and not mc.spawner.alive.is_empty(), 300), "first wave is out")
	var wave := mc.spawner.wave
	mc.spawner.debug_kill_all()
	check(mc.spawner.alive.is_empty(), "first wave is down")
	get_tree().paused = true
	await step(int(mc.spawner.wave_gap_s * 60.0) + 90, false)
	check(mc.spawner.wave == wave and mc.spawner.alive.is_empty(), "no new wave while paused (wave %d -> %d, %d alive)" % [wave, mc.spawner.wave, mc.spawner.alive.size()])
	get_tree().paused = false
	check(await wait_until(func() -> bool: return mc.spawner.wave > wave, 300), "the next wave comes after unpausing")

func exit_during_aftermath() -> void:
	await load_mission("res://levels/missions/mission_05.tscn")
	m.process_mode = Node.PROCESS_MODE_PAUSABLE
	var exit := (mc.level.get_node("mission_end") as Node3D).global_position + Vector3(0, 0.1, 0)
	player.global_position = (mc.level.get_node("lift_centre") as Node3D).global_position + Vector3(0, 0.1, 0)
	check(await wait_until(func() -> bool: return mc.story.boss != null, 900), "the Regent is waiting")
	await step(90)
	player.global_position = exit
	mc.story.boss.debug_kill()
	check(mc.state == &"final_clear", "boss down")
	var mercy_seen := false
	var before := fails
	for i in 400:
		player.health.heal_full()
		if talk_open() == null and not mercy_seen:
			player.global_position = exit
		await step(1, false)
		if talk_open() != null:
			mercy_seen = true
			break
		check(mc.state == &"final_clear" and not console_open(), "nothing ends before the conversation (frame %d, state %s)" % [i, mc.state])
		if fails > before:
			break
	check(mercy_seen, "the mercy conversation plays")
	if talk_open() != null:
		check(not console_open(), "the console is not open under the conversation")
		talk_open().skip()
	player.global_position = exit
	check(await wait_until(console_open, 120), "then the exit opens the console")
