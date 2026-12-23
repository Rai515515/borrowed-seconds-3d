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
	var list: Array = text.lines.get(beat, [])
	if TimeDebt.debt >= TimeDebt.credit_line - 0.001:   # all her seconds are spent: she has none left to talk with
		list = list.filter(func(l: Array) -> bool: return l[0] != "MARA")
	hud.say(list)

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
		_meet(e)
		if e is Pinger:
			say("pinger")
		if e is Bailiff:
			say("bailiff")
		if e.data.id == &"winder":
			say("winder")

## First time he ever meets something new: one line, once per save.
const BESTIARY: StoryData = preload("res://data/story/bestiary_story.tres")

func _meet(e: Clocker) -> void:
	for id in ["elite" if e.elite else "", String(e.data.id)]:
		if BESTIARY.lines.has(id) and not Save.model.talked("met_" + id):
			Save.model.mark_talked("met_" + id)
			hud.say(BESTIARY.lines[id])

func _on_arena_started(a: int) -> void:
	say("a%d_start" % (a + 1))
	objective("a%d" % (a + 1))

func _on_arena_cleared(a: int) -> void:
	if not first_mission:
		say("a%d_clear" % (a + 1))
		objective("alley%d" % (a + 1) if a < mc.arena_count - 1 else ("end" if text.objectives.has("end") else "a%d" % (a + 1)))
		hud.set_timer(-1.0)
		if mc.mission_id == "2" and a == 0:
			_spawn_courier(Vector3(3, 0.05, -17), ROOF_PATH)
		if mc.mission_id == "2" and a == 3:
			_watcher(Vector3(6.0, 3.0, -135.8))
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

## Mission 2: the Courier crosses the roofs by the plank bridges.
const ROOF_PATH: Array[Vector3] = [Vector3(4, 0, -19), Vector3(4, 0.6, -24), Vector3(0, 0.6, -26), Vector3(4, 0.6, -28.5), Vector3(4, 1.2, -33), Vector3(0, 1.2, -36.5)]

func _spawn_courier(at: Vector3 = Vector3(0, 0.05, -19.5), path: Array[Vector3] = []) -> void:
	courier = (load("res://enemies/courier/courier.tscn") as PackedScene).instantiate()
	if not path.is_empty():
		courier.path = path
	mc.spawner.enemy_root.add_child(courier)
	courier.global_position = at
	courier.caught.connect(func() -> void:
		courier_done = true
		courier_caught = true
		say("courier_got")
		PopText.spawn(get_tree().current_scene, mc.player.global_position + Vector3(0, 2.4, 0), "+150 CHIPS", Color(1.0, 0.85, 0.2))
		Events.courier_caught.emit())
	courier.escaped.connect(func() -> void:
		courier_done = true
		say("courier_lost"))

## Debt is Mara's time: she reacts when it gets deep, and again when it is paid back (once per fight).
var _deep: bool = false

func _watch_debt() -> void:
	if not _deep and TimeDebt.debt >= TimeDebt.credit_line * 0.5:
		_deep = true
		say("debt_half")
	elif _deep and TimeDebt.debt <= 0.01:
		_deep = false
		say("debt_paid")

## The Collector only looks on (end of the roofs): a figure, not a fight.
func _watcher(at: Vector3) -> void:
	var v := (load("res://player/visual/player_visual.tscn") as PackedScene).instantiate() as PlayerVisual
	v.model = load("res://assets/models/collector/bs3d_boss_collector.glb")
	v.coat_follow = false
	mc.level.add_child(v)
	v.scale = Vector3.ONE * 1.3
	v.global_position = at
	var d := mc.player.global_position - at
	v.rotation.y = atan2(-d.x, -d.z)
	v.play(&"Idle")
	for i in 3:
		HitSpark.spawn(get_tree().current_scene, at + Vector3(0, 0.8 + i * 0.7, 0), Color(1.0, 0.15, 0.8), 1.6)

func _spawn_extras(list: Array) -> void:
	for e in list:
		extras.append(mc.spawner.spawn_enemy(e[0], e[1], false))

func clear_extras() -> void:
	for e in extras:
		if is_instance_valid(e):
			e.queue_free()
	extras.clear()

func _process(_delta: float) -> void:
	if mc == null:
		return
	_watch_debt()
	var z := mc.player.global_position.z
	if courier != null and is_instance_valid(courier) and courier.running_away:
		say("courier")
	if mc.state == &"arena" and mc.spawner.hold_left >= 0.0:
		hud.set_timer(mc.spawner.hold_left, mc.spawner.waves.hold_s)
	elif hud.timer_bar.visible:
		hud.set_timer(-1.0)
	if _flags.get("alley2_armed", false) and z < -50.5:
		_flags["alley2_armed"] = false
		_spawn_extras([["rusher", Vector3(0, 0, -57)], ["pinger", Vector3(0, 0, -59)]])
	if first_mission and courier_done and mc.state == &"between" and mc.next_arena == 1 and hud.objective.text == StoryData.with_keys(text.objectives["courier"]):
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
	var scene := mc.boss_scene if mc.boss_scene != null else load("res://enemies/collector/collector.tscn") as PackedScene
	boss = scene.instantiate()
	mc.spawner.enemy_root.add_child(boss)
	boss.dmg_mult = mc.spawner.waves.dmg_mult
	boss.max_phase = mc.boss_phases
	if mc.boss_hp_mult != 1.0:
		boss.health.max_health *= mc.boss_hp_mult
		boss.health.heal_full()
	boss.centre = Vector3(zone.global_position.x, mc.floor_y(zone.global_position), zone.global_position.z)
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

# ---------- memories and the ending ----------
## Plays this mission's memory the first time it is recovered. Returns false when there is nothing to play.
func play_memory(after: Callable) -> bool:
	var flag := "memory_%s" % mc.mission_id
	if text.memory_scene == "" or Save.model.talked(flag):
		return false
	Save.model.mark_talked(flag)
	Save.write()
	var mem := (load(text.memory_scene) as PackedScene).instantiate() as MemoryPlayer
	mem.captions = text.memory_lines
	mem.finished.connect(func(_skipped: bool) -> void: after.call())
	mc.add_child(mem)
	return true

func wants_ending() -> bool:
	return text.texts.has("ending_pay")

## The last choice. The third way only shows for S everywhere or hardly any borrowing (SaveModel.gift_open).
func play_ending(after: Callable) -> void:
	Save.model.note_borrowed(mc.mission_id, TimeDebt.borrowed)
	hud.hide_banner_now()
	var ask := EndingChoice.open(mc, text, Save.model.gift_open(mc.current_grade()))
	ask.chosen.connect(func(id: String) -> void:
		Save.model.mark_talked("ending_" + id)
		Save.model.ending = id
		Save.write()
		var mem := (load("res://ui/memory/ending_%s.tscn" % id) as PackedScene).instantiate() as MemoryPlayer
		mem.captions = text.lines.get("ending_" + id, [])
		mem.finished.connect(func(_skipped: bool) -> void: Credits.open(mc).finished.connect(func() -> void: after.call()))
		mc.add_child(mem))
