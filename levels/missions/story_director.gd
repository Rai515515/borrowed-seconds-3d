class_name StoryDirector
extends Node
## Mission beats: subtitle lines, objective line, hold timer and the Collector. Text lives in the story file (default
## data/story/mission_01_story.tres; a missing line or objective is just not shown). The noodle-stall owner, the
## Courier chase and the alley encounters are Mission 1 set pieces and only play when mission_id is "1".
## Child of MissionController.
const ITO_POS := Vector3(-8.2, 0.0, -4.0)
const BOSS_TITLE_S := 1.6
var mc: MissionController
var first_mission: bool = true
var hud: Hud
var text: StoryData = preload("res://data/story/mission_01_story.tres")
var ito: PlayerVisual
var courier: Courier
var courier_done: bool = false
var courier_caught: bool = false
var boss: Collector
var boss_active: bool = false
var boss_beaten: bool = false
var minions: Array = []
var extras: Array = []          # alley enemies (not part of any arena)
var _said: Dictionary = {}
var _flags: Dictionary = {}

func setup(controller: MissionController) -> void:
	mc = controller
	hud = mc.hud
	first_mission = mc.mission_id == "1"
	if mc.story_data != null:
		text = mc.story_data
	mc.arena_started.connect(_on_arena_started)
	mc.arena_cleared.connect(_on_arena_cleared)
	mc.spawner.wave_started.connect(_on_wave)
	if first_mission:
		_make_ito()
	say("intro")
	objective("intro")

func say(beat: String, once: bool = true) -> void:
	if once and _said.has(beat):
		return
	_said[beat] = true
	hud.say(text.lines.get(beat, []))

func objective(beat: String) -> void:
	hud.set_objective(text.objectives.get(beat, ""))

func _make_ito() -> void:
	ito = (load("res://player/visual/player_visual.tscn") as PackedScene).instantiate()
	ito.model = load("res://assets/third_party/quaternius_ual/ual1.glb")
	ito.coat_follow = false
	ito.rim = false
	mc.level.add_child(ito)
	ito.global_position = ITO_POS
	ito.rotation.y = -PI / 2   # faces the street (+X)
	ito.play(&"Crouch_Idle")

func _on_wave(_arena: int, _wave: int, _count: int) -> void:
	for e in mc.spawner.alive:
		if e is Pinger:
			say("pinger")
		if e is Bailiff:
			say("bailiff")

func _on_arena_started(a: int) -> void:
	say("a%d_start" % (a + 1))
	objective("a%d" % (a + 1))

func _on_arena_cleared(a: int) -> void:
	if not first_mission:
		say("a%d_clear" % (a + 1))
		hud.set_timer(-1.0)
		return
	if a == 0:
		say("a1_clear")
		objective("courier")
		ito.play(&"Idle_Talking")
		_spawn_courier()
		_spawn_extras([["pinger", Vector3(-2.5, 0, -24)], ["pinger", Vector3(2.5, 0, -28)]])
	elif a == 1:
		say("a2_clear")
		objective("alley2")
		hud.set_timer(-1.0)
		_flags["alley2_armed"] = true

func _spawn_courier() -> void:
	courier = (load("res://enemies/courier/courier.tscn") as PackedScene).instantiate()
	mc.spawner.enemy_root.add_child(courier)
	courier.global_position = Vector3(0, 0.05, -19.5)
	courier.caught.connect(func() -> void:
		courier_done = true
		courier_caught = true
		say("courier_got")
		PopText.spawn(get_tree().current_scene, mc.player.global_position + Vector3(0, 2.4, 0), "+150 CHIPS", Color(1.0, 0.85, 0.2))
		Events.courier_caught.emit())
	courier.escaped.connect(func() -> void:
		courier_done = true
		say("courier_lost"))

func _spawn_extras(list: Array) -> void:
	for e in list:
		extras.append(mc.spawner.spawn_enemy(e[0], e[1], false))

func _process(_delta: float) -> void:
	if mc == null:
		return
	var z := mc.player.global_position.z
	if courier != null and is_instance_valid(courier) and courier.running_away:
		say("courier")
	if mc.state == &"arena" and mc.spawner.hold_left >= 0.0:
		hud.set_timer(mc.spawner.hold_left, mc.spawner.waves.hold_s)
	elif hud.timer_bar.visible:
		hud.set_timer(-1.0)
	if _flags.get("alley2_armed", false) and z < -50.5:
		_flags["alley2_armed"] = false
		_spawn_extras([["bailiff", Vector3(0, 0, -57)], ["pinger", Vector3(0, 0, -61)]])
	if first_mission and courier_done and mc.state == &"between" and mc.next_arena == 1 and hud.objective.text == text.objectives["courier"]:
		objective("alley1")

# ---------- boss ----------
func _t(key: String) -> String:
	return text.texts.get(key, "")

func start_boss() -> void:
	boss_active = true
	mc.state = &"arena"
	say("boss")
	objective("boss")
	hud.set_wave_text("")
	_spawn_boss()
	hud.boss_title(_t("boss_name"), BOSS_TITLE_S)

func _spawn_boss() -> void:
	var zone := mc.level.get_node("arena_%02d_zone" % mc.arena_count) as Node3D
	boss = (load("res://enemies/collector/collector.tscn") as PackedScene).instantiate()
	mc.spawner.enemy_root.add_child(boss)
	boss.centre = Vector3(zone.global_position.x, 0, zone.global_position.z)
	boss.global_position = boss.centre + Vector3(0, 0.05, -6)
	boss.warp_in(1.0)
	boss.phase_changed.connect(func(p: int) -> void:
		say("phase%d" % p)
		mc.loot.grace())
	boss.summon_requested.connect(func(types: Array) -> void:
		for i in types.size():
			if minions.filter(func(m: Variant) -> bool: return is_instance_valid(m) and m.is_alive()).size() < 4:
				minions.append(mc.spawner.spawn_enemy(types[i], boss.centre + Vector3(-7.0 + 14.0 * i, 0, 3), false)))
	boss.defeated.connect(_on_boss_defeated)
	hud.set_boss(boss)
	hud.boss_name.text = _t("boss_name")

func _clear_fight() -> void:
	for m in minions:
		if is_instance_valid(m):
			m.queue_free()
	minions.clear()
	get_tree().call_group("orbs", "queue_free")
	get_tree().call_group("floor_marks", "queue_free")

## Checkpoint: dying to the boss restarts the boss, not the arena.
func restart_boss() -> void:
	_clear_fight()
	if is_instance_valid(boss):
		boss.queue_free()
	hud.set_boss(null)
	TimeDebt.seconds = 5.0
	TimeDebt.debt = 0.0
	TimeDebt.noticed = false
	TimeDebt.set_overclock(false)
	hud.show_banner(_t("boss_retry"), 2.0)
	_spawn_boss()

func _on_boss_defeated() -> void:
	boss_beaten = true
	boss_active = false
	TimeDebt.slow_mo(0.05, 0.5)
	_clear_fight()
	for i in 4:
		HitSpark.spawn(get_tree().current_scene, boss.global_position + Vector3(0, 2.4, 0), Color(0.95, 0.95, 1.0), 2.5)
	Sfx.play(get_tree().current_scene, "break")
	PopText.spawn(get_tree().current_scene, boss.global_position + Vector3(0, 3.2, 0), _t("boss_cracked"), Color(1.0, 1.0, 1.0))
	say("boss_dead")
	objective("end")
	mc.state = &"final_clear"
	hud.show_banner(_t("boss_down"), 3.0)
