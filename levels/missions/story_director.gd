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
var aftermath_pending: bool = false   # the post-boss conversation has not finished: the exit waits for it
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
	objective("intro")
	if INTRO.has(mc.mission_id):
		_intro.call_deferred()
	else:
		say("intro")

# ---------- conversations (TalkScene, text in data/story/scenes.gd) ----------
const INTRO := {"7": "m7_wall", "10": "m10_floor", "11": "m11_offer"}
const AFTER := {"1": "m1_after", "2": "m2_after", "3": "m3_after", "9": "m9_after", "10": "m10_after", "12": "m12_after"}
const BOSS := {"1": "m1_boss", "4": "m4_boss", "12": "m12_boss", "5": "m5_boss"}
const WON := {"4": "m4_won", "8": "m8_key", "5": "m5_mercy"}
var figures: Dictionary = {}         # speaker -> somebody standing in the level (HubNpc)

func _intro() -> void:
	var at := mc.player.global_position
	var who := {}
	match mc.mission_id:
		"7":
			who = {"ORU": figure("ORU", at + Vector3(1.9, 0, -1.1))}
		"10":
			who = {"MARA": figure("MARA", at + Vector3(-1.8, 0, -0.9))}
		"11":
			who = {"MARA": figure("MARA", at + Vector3(-1.9, 0, -0.6)), "ORIN": figure("ORIN", at + Vector3(1.9, 0, -0.5))}
	var on_floor := Vector3(at.x, mc.floor_y(at + Vector3(0, 0.5, 0)) + 0.02, at.z)
	talk(INTRO[mc.mission_id], who, [[mc.player, on_floor, on_floor + Vector3(0, 0, -3)]], func() -> void: say("intro"))

## Somebody who is really there. The same person is moved, never doubled.
func figure(who: String, at: Vector3, look: Vector3 = Vector3.INF) -> HubNpc:
	if not figures.has(who) or not is_instance_valid(figures[who]):
		var gear: String = {"MARA": "mara_real", "ORIN": "orin", "ORU": "oru"}[who]
		var n := HubNpc.spawn("citizen_a", gear)
		mc.level.add_child(n)
		figures[who] = n
	var f := figures[who] as HubNpc
	f.global_position = Vector3(at.x, mc.floor_y(at + Vector3(0, 1.0, 0)), at.z)
	f.face_point(mc.player.global_position if look == Vector3.INF else look)
	return f

## Plays a conversation once per save; `then` always runs, also when it was seen before.
func talk(id: String, who: Dictionary = {}, places: Array = [], then: Callable = Callable(), cue: Callable = Callable()) -> void:
	if not Scenes.has(id) or Save.model.talked("scene_" + id):
		if cue.is_valid():
			for l in Scenes.of(id):
				if l[0] == "@":
					cue.call(l[1])
		if then.is_valid():
			then.call()
		return
	Save.model.mark_talked("scene_" + id)
	hud.hide_banner_now()
	hud._lines.clear()
	var actors := {"DEXTER": mc.player}
	actors.merge(who)
	var t := TalkScene.play(mc, Scenes.of(id), actors, places, cue)
	if then.is_valid():
		t.finished.connect(then)

func say(beat: String, once: bool = true) -> void:
	if once and _said.has(beat):
		return
	_said[beat] = true
	hud.say(text.lines.get(beat, []))

func objective(beat: String) -> void:
	hud.set_objective(text.objectives.get(beat, ""))

func _make_ito() -> void:
	ito = (load("res://player/visual/player_visual.tscn") as PackedScene).instantiate()
	ito.model = load("res://assets/models/npc_ito/bs3d_npc_ito.glb")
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
		if mc.mission_id == "10" and a == 2 and not Save.model.talked("scene_m10_key"):
			var bench := mc.player.global_position + Vector3(-1.7, 0, -0.8)
			talk("m10_key", {"MARA": figure("MARA", bench)}, [], func() -> void: say("a3_clear"))
		else:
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

## Debt is a loan from the Tower: somebody reacts when it gets deep, and again when it is paid back (once per fight).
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
	objective("boss")
	hud.set_wave_text("")
	Music.play("regent" if mc.mission_id == "5" else "boss")
	Sfx.play(mc, "bell")
	if mc.mission_id == "5" and mc.pieces != null:
		mc.pieces.dry()
	_spawn_boss()
	var go := func() -> void:
		say("boss")
		hud.boss_title(_t("boss_name"), BOSS_TITLE_S)
		_to_the_side()
	if not BOSS.has(mc.mission_id):
		go.call()
		return
	var c := boss.centre
	var who := {}
	var places := [[mc.player, c + Vector3(0, 0.05, 3.4), c], [boss, c + Vector3(0, 0.05, -2.8), c + Vector3(0, 0, 3)]]
	match mc.mission_id:
		"1", "4":
			who["COLLECTOR"] = boss
	if mc.mission_id in ["4", "12", "5"]:
		who["MARA"] = figure("MARA", c + Vector3(-2.0, 0, 4.6), c)
	if mc.mission_id in ["12", "5"]:
		who["ORIN"] = figure("ORIN", c + Vector3(2.0, 0, 4.7), c)
	if mc.mission_id == "12":
		who["TOWER SYSTEM"] = boss
	if mc.mission_id == "5":
		who["REGENT"] = boss
	talk(BOSS[mc.mission_id], who, places, go)

## Friends step out of the fight (they have no body to bump into).
func _to_the_side() -> void:
	if boss == null or not is_instance_valid(boss):
		return
	var r := 9.6 if mc.mission_id == "5" else 11.5
	for k in {"MARA": -1.0, "ORIN": 1.0}:
		if figures.has(k):
			figure(k, boss.centre + Vector3((-1.0 if k == "MARA" else 1.0) * r, 0, 1.5), boss.centre)

## The end of the first phase: the mask comes off (once per save as a scene, every time as a fact).
var revealed: bool = false

func _reveal() -> void:
	revealed = true
	var g := boss as Regent
	var c := g.centre
	var cue := func(what: String) -> void:
		if what == "mask_off" and is_instance_valid(g):
			g.drop_mask()
		elif what == "named":
			hud.boss_name.text = _t("boss_name_2")
	var then := func() -> void:
		say("phase2")
		_to_the_side()
	if mc.player.state_name == &"dead":
		cue.call("mask_off")
		cue.call("named")
		return
	get_tree().call_group("orbs", "queue_free")
	var who := {"REGENT": g, "FRANK": g, "MARA": figure("MARA", c + Vector3(-2.1, 0, 3.6), c), "ORIN": figure("ORIN", c + Vector3(2.2, 0, 3.9), c)}
	talk("m5_reveal", who, [[mc.player, c + Vector3(0, 0.05, 2.6), c], [g, c + Vector3(0, 0.05, -2.2), c + Vector3(0, 0, 3)]], then, cue)

## Phase 3: two command links between his wrist and the regulator.
func _links() -> void:
	var g := boss as Regent
	g.link_jammed.connect(func(first: bool) -> void: hud.say([["MARA", "Got one! Go!"]] if first else [["ORIN", "That one's mine!"]]))
	for s in [-1.0, 1.0]:
		var at := Node3D.new()
		at.name = "link_%s" % ("l" if s < 0 else "r")
		mc.level.add_child(at)
		at.global_position = g.centre + Vector3(7.4 * s, 0, 0)
		at.rotation.y = PI / 2 * s
		var t := MissionTarget.make("relay", mc.level, at, false)
		g.links.append(t)
		t.broken.connect(func(_x: MissionTarget) -> void:
			PopText.spawn(get_tree().current_scene, at.global_position + Vector3(0, 3.0, 0), "LINK BROKEN", Color(1.0, 0.85, 0.3))
			if is_instance_valid(g) and not g.linked():
				say("links")
				g.add_stagger(9999.0))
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
		mc.loot.grace()
		if boss is Regent and p == 2:
			_reveal()
			return
		say("phase%d" % p)
		if boss is Regent and p == 3:
			_links())
	boss.summon_requested.connect(func(types: Array) -> void:
		_spawn_boss_helpers(types, zone))
	boss.defeated.connect(_on_boss_defeated)
	hud.set_boss(boss)
	hud.boss_name.text = _t("boss_name")
	if boss is Regent and revealed:                 # he does not put it back on for a second try
		(boss as Regent).drop_mask(true)
		hud.boss_name.text = _t("boss_name_2")

## Keep the original two-enemy spread, but fit larger groups within the arena.
## The Foreman can call three Tickers: the old -7 + 14*i sent the third one to x=21.
func _spawn_boss_helpers(types: Array, zone: Node3D) -> void:
	if not is_instance_valid(boss) or types.is_empty():
		return
	var span := minf(7.0, maxf(zone.scale.x - 1.0, 0.5))
	var forward := minf(3.0, maxf(zone.scale.z - 1.0, 0.5))
	for i in types.size():
		if minions.filter(func(m: Variant) -> bool: return is_instance_valid(m) and m.is_alive()).size() >= 4:
			break
		var x := -span if types.size() == 1 else lerpf(-span, span, float(i) / float(types.size() - 1))
		var pos := boss.centre + Vector3(x, 0.0, forward)
		minions.append(mc.spawner.spawn_enemy(types[i], pos, false))

func _clear_fight() -> void:
	for m in minions:
		if is_instance_valid(m):
			m.queue_free()
	minions.clear()
	get_tree().call_group("orbs", "queue_free")
	get_tree().call_group("floor_marks", "queue_free")
	if is_instance_valid(boss) and boss is Regent:
		for l in (boss as Regent).links:
			if is_instance_valid(l):
				l.queue_free()
		(boss as Regent).links.clear()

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
	_boss_at = boss.global_position
	Music.play("memory" if mc.mission_id in ["4", "5"] else mc.mission_music())
	TimeDebt.slow_mo(0.05, 0.5)
	_clear_fight()
	for i in 4:
		HitSpark.spawn(get_tree().current_scene, boss.global_position + Vector3(0, 2.4, 0), Color(0.95, 0.95, 1.0), 2.5)
	Sfx.play(get_tree().current_scene, {"1": "tear", "4": "tear", "5": "slam"}.get(mc.mission_id, "kill"))
	PopText.spawn(get_tree().current_scene, boss.global_position + Vector3(0, 3.2, 0), _t("boss_cracked"), Color(1.0, 1.0, 1.0))
	mc.state = &"final_clear"
	var go := func() -> void:
		say("boss_dead")
		objective("end")
		hud.show_banner(_t("boss_down"), 3.0)
	if WON.has(mc.mission_id):
		aftermath_pending = true
		var after := func() -> void:
			aftermath_pending = false
			go.call()
		_won.call_deferred(after)
	else:
		go.call()

func _won(go: Callable) -> void:
	if get_tree() == null:
		return
	if not Save.model.talked("scene_" + WON[mc.mission_id]):
		await get_tree().create_timer(1.3, false).timeout
	if not is_inside_tree():
		return
	var p := mc.player.global_position
	var b: Vector3 = _boss_at if _boss_at != Vector3.INF else p + Vector3(0, 0, -2)
	var to := Vector3(b.x - p.x, 0, b.z - p.z)
	to = to.normalized() if to.length() > 0.3 else Vector3(0, 0, -1)
	var side := to.cross(Vector3.UP)
	match mc.mission_id:
		"4":
			var o := figure("ORIN", b, p)
			talk("m4_won", {"ORIN": o, "MARA": figure("MARA", b - to * 1.5 - side * 1.7, b)}, [[mc.player, b - to * 2.1 + Vector3(0, 0.05, 0), b]], go)
		"8":
			talk("m8_key", {}, [], go)
		"5":
			var who := {"FRANK": boss, "MARA": figure("MARA", b - to * 2.2 - side * 2.0, b), "ORIN": figure("ORIN", b - to * 2.4 + side * 2.1, b)}
			talk("m5_mercy", who, [[mc.player, b - to * 2.2 + Vector3(0, 0.05, 0), b]], go)

var _boss_at: Vector3 = Vector3.INF
# ---------- memories and the ending ----------
## Plays this mission's memory the first time it is recovered, then what they say about it. False when there is nothing to play.
func play_memory(after: Callable) -> bool:
	var flag := "memory_%s" % mc.mission_id
	if Save.model.talked(flag) or (text.memory_scene == "" and not AFTER.has(mc.mission_id)):
		return false
	Save.model.mark_talked(flag)
	hud.clear_panel.visible = false
	var talk_now := func() -> void:
		var p := mc.player.global_position
		var f := mc.player.facing
		var who := {}
		if mc.mission_id in ["9", "10", "12"]:
			who["MARA"] = figure("MARA", p + f * 1.6 - f.cross(Vector3.UP) * 0.9)
		if mc.mission_id == "12":
			who["ORIN"] = figure("ORIN", p + f * 1.7 + f.cross(Vector3.UP) * 1.2)
		talk(AFTER.get(mc.mission_id, ""), who, [], after)
		Save.write()
	if text.memory_scene == "":
		talk_now.call()
	else:
		_film(text.memory_scene, text.memory_lines, talk_now)
	return true

func _film(path: String, captions: Array, then: Callable) -> void:
	var mem := (load(path) as PackedScene).instantiate() as MemoryPlayer
	mem.captions = captions
	mem.finished.connect(func(_skipped: bool) -> void:
		Ambience.scene_over()
		then.call())
	mc.add_child(mem)

func wants_ending() -> bool:
	return text.lines.has("ending_restored")

## The console, Frank's fate, the city, Ito's stall; the extra scene for S everywhere or hardly any borrowing; credits.
func play_ending(after: Callable) -> void:
	Save.model.note_borrowed(mc.mission_id, TimeDebt.borrowed)
	hud.hide_banner_now()
	var extra: bool = Save.model.gift_open(mc.current_grade())
	RootConsole.open(mc).restored.connect(func() -> void:
		Save.model.ending = "restored"
		Save.model.mark_talked("ending_restored")
		if extra:
			Save.model.mark_talked("ending_extra")
		Save.write()
		var credits := func() -> void: Credits.open(mc).finished.connect(func() -> void: after.call())
		var last := func() -> void:
			if extra:
				_film("res://ui/memory/ending_extra.tscn", text.lines["ending_extra"], credits)
			else:
				credits.call()
		var table := func() -> void: _film("res://ui/memory/ending_table.tscn", text.lines["ending_table"], last)
		var city := func() -> void: _film("res://ui/memory/ending_city.tscn", text.lines["ending_restored"], table)
		var c := mc.player.global_position
		var who := {"MARA": figure("MARA", c + Vector3(-1.8, 0, 1.4)), "ORIN": figure("ORIN", c + Vector3(1.9, 0, 1.6))}
		if is_instance_valid(boss):
			boss.global_position = c + Vector3(0.3, 0, 3.2)
			boss.visual.play(&"Idle")
			boss.pivot.rotation.y = 0.0
			who["FRANK"] = boss
		talk("m5_fate", who, [[mc.player, c, c + Vector3(0.3, 0, 3.2)]], city))
