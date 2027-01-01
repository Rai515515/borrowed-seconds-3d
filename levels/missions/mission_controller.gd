class_name MissionController
extends Node
## Mission flow (DRAFT framework; M3 hardens it). Plain node inside the level scene. Missions have 1-5 arenas, counted
## from the level's arena_0N_zone nodes; a level needs gate_01..gate_(2N-1). Id, title, waves and boss are settings below.
## Arena rule (GDD): player enters arena_0N_zone -> that arena's gates close -> waves -> exit gate opens.
## Gates of arena N: gate_(2N-1) in / gate_(2N) out, none out of the last. Exit gates also open the next arena's entry
## gate, so the alley is one walk.
signal arena_started(arena: int)
signal arena_cleared(arena: int)
signal mission_cleared(stats: Dictionary)
const GATE_RISE := 3.8
const GATE_TIME := 0.6
const MAX_ARENAS := 5
const LIGHT_COLORS := {
	"cyan": Color(0.0, 0.85, 1.0), "magenta": Color(1.0, 0.15, 0.7),
	"amber": Color(1.0, 0.6, 0.2), "green": Color(0.3, 1.0, 0.4)}
const TRAINING_SCENE := "res://levels/test/arena_m1.tscn"

@export var mission_id: String = "1"          # save key for best_rank / best_time (H7); "1" also plays Mission 1's set pieces
@export var title: String = ""                # empty = the title in the story file
@export var waves: MissionWaves               # empty = the WaveSpawner's own
@export var story_data: StoryData             # empty = Mission 1's story file
var arena_count: int = 0

## Found by name among our siblings in mission_01.tscn (node-typed exports did not resolve from the .tscn in 4.7).
var player: Player
var hud: Hud
var spawner: WaveSpawner
var nav_region: NavigationRegion3D
var level: Node3D
var rig: CameraRig
var gates: Dictionary = {}          # int -> MeshInstance3D
var gate_open: Dictionary = {}
var _gate_tw: Dictionary = {}
var zones: Array[Area3D] = []
var end_area: Area3D
var state: StringName = &"start"    # start, between, arena, final_clear, done
var story: StoryDirector
var marker: ObjectiveMarker
@export var boss_enabled: bool = true
@export var boss_scene: PackedScene        # empty = the Collector
@export var boss_hp_mult: float = 1.0
@export var boss_phases: int = 3
@export var time_par: float = 1.0           # longer missions get longer rank times (1 = Mission 1)
var pieces: SetPieces
var fair: FairPlay
var hazards: Hazards
var _gate_y: Dictionary = {}       # closed height of each gate (rooftop gates do not stand at 0)
var loot: Loot
var current_arena: int = -1
var next_arena: int = 0
var elapsed: float = 0.0
var damage_taken: float = 0.0
var deaths: int = 0
var nav_bake_ms: int = -1
var stats: Dictionary = {}
var current_zone: int = -1
var _zone_nodes: Array = []      # per zone: meshes, lights, probes
var _zone_z: Array[Vector2] = [] # per zone: z range

func _ready() -> void:
	add_to_group("mission")
	var root := get_parent()
	player = root.get_node("Player")
	hud = root.get_node("Hud")
	spawner = root.get_node("WaveSpawner")
	nav_region = root.get_node("NavRegion")
	level = root.get_node("NavRegion/Level")
	rig = root.get_node("CameraRig")
	TimeDebt.reset_run(Save.model.value("reserve"), Save.model.value("credit"))
	StyleMeter.reset()
	var t0 := Time.get_ticks_msec()
	if nav_region != null:
		nav_region.bake_navigation_mesh(false)
		nav_bake_ms = Time.get_ticks_msec() - t0
	arena_count = 0
	while arena_count < MAX_ARENAS and level.has_node("arena_%02d_zone" % (arena_count + 1)):
		arena_count += 1
	if waves != null:
		spawner.waves = waves
	# Decode and retain this mission's roster behind the scene-loading wipe on
	# web, rather than synchronously reading each scene in the first fight.
	if OS.has_feature("web"):
		spawner.prime_enemy_scenes()
	for i in range(1, arena_count * 2):
		gates[i] = level.get_node("gate_%02d" % i)
		gate_open[i] = false
		_gate_y[i] = (gates[i] as Node3D).position.y
	CameraRig.setup_level_layers(level)
	CameraRig.setup_overhead(level as Node3D)
	CameraRig.setup_level_fade(level)
	_make_zones()
	_make_lights()
	_setup_streaming()
	GraphicsQuality.configure_world(root)
	if not self is OvertimeController:
		preload("res://levels/missions/district_finish.gd").apply(root, zones, mission_music())
	var sp := level.get_node("spawn_player") as Node3D
	player.global_position = sp.global_position + Vector3(0, 0.05, 0)
	player.spawn_transform = player.global_transform
	rig.target = player
	rig.global_position = player.global_position + Vector3(0, rig.pivot_height, 0)
	hud.bind_player(player)
	var threats := preload("res://ui/hud/threat_marks.gd").new()
	threats.player = player
	hud.add_child(threats)
	spawner.level = level
	spawner.enemy_root = get_parent().get_node("Enemies")
	spawner.player = player
	spawner.wave_started.connect(_on_wave_started)
	spawner.wave_cleared.connect(_on_wave_cleared)
	spawner.arena_finished.connect(_on_arena_finished)
	player.respawned.connect(_on_player_respawned)
	Events.hit_landed.connect(_on_hit_landed)
	Events.player_died.connect(func() -> void:
		deaths += 1
		Sfx.play(self, "fall")
		Save.model.falls += 1
		hud.show_banner("YOU FELL - TRY AGAIN", 2.0))
	Events.perfect_dodge.connect(func() -> void: Sfx.play(self, "perfect"))
	Music.play(mission_music())
	Ambience.enter("overtime" if self is OvertimeController else mission_id)
	story = StoryDirector.new()
	story.name = "Story"
	add_child(story)
	story.setup(self)
	marker = ObjectiveMarker.new()
	hud.add_child(marker)
	loot = Loot.new()
	loot.name = "Loot"
	add_child(loot)
	loot.setup(self)
	pieces = SetPieces.new()
	pieces.name = "SetPieces"
	add_child(pieces)
	pieces.setup(self)
	fair = FairPlay.new()
	fair.name = "FairPlay"
	add_child(fair)
	fair.setup(self)
	hazards = Hazards.new()
	hazards.name = "Hazards"
	add_child(hazards)
	hazards.setup(self)
	TimeDebt.collector_noticed.connect(_on_collector_noticed)
	GameState.set_state(StringName("mission_" + mission_id))
	hud.show_banner(_headline(), 3.0)
	state = &"between"
	set_gate(1, true)

func _headline() -> String:
	var t := title if title != "" else story.text.title
	return "MISSION %d: %s" % [Campaign.number(mission_id), t] if Campaign.ORDER.has(mission_id) else t

var _frames: int = 0

func _physics_process(_delta: float) -> void:
	_frames += 1
	_catch_fall()
	# re-check every frame: body_entered fires at the box edge, before the player's origin is inside
	if state == &"between" and next_arena < zones.size() and _frames >= 3:
		var a := zones[next_arena]
		var half := (a.get_child(0) as CollisionShape3D).shape.size * 0.5 as Vector3
		var d := (player.global_position - a.global_position).abs()
		if d.x <= half.x and d.z <= half.z:
			start_arena(next_arena)
	if state == &"final_clear" and _frames >= 3 and end_area.overlaps_body(player):
		_on_end_entered(player)

func _process(delta: float) -> void:
	if state != &"done":
		elapsed += delta
	_stream()
	_guide()

## D02/D03: always show where to go when nobody is fighting.
func _guide() -> void:
	if marker == null:
		return
	if state == &"final_clear" and not story.aftermath_pending:
		var door := end_area.global_position - Vector3(0, 1.5, 0)
		marker.point_at(door, get_parent() as Node3D, "PAWN SHOP" if mission_id == "1" else "EXIT")
	elif state == &"between" and next_arena < zones.size():
		if story.courier != null and is_instance_valid(story.courier) and not story.courier_done:
			marker.point_at(story.courier.global_position, get_parent() as Node3D)
		else:
			var z := zones[next_arena]
			marker.point_at(Vector3(z.global_position.x, floor_y(z.global_position), z.global_position.z), get_parent() as Node3D)
	else:
		marker.clear()

func _setup_streaming() -> void:
	# only the zone you are in and its neighbours are drawn (collision stays on everywhere)
	var order: Array[String] = ["zone_start"]
	for i in arena_count:
		if i > 0:
			order.append("zone_alley%d" % i)
		order.append("zone_a%d" % (i + 1))
	for zn in order:
		var mi := level.get_node(zn) as MeshInstance3D
		var box := mi.global_transform * mi.get_aabb()
		_zone_z.append(Vector2(box.position.z, box.end.z))
		_zone_nodes.append([mi])
	var things: Array[Node] = []
	for n in level.get_children():
		if n is OmniLight3D:
			things.append(n)
	if get_parent().has_node("NightLook"):
		things.append_array(get_parent().get_node("NightLook").get_children())
	for t in things:
		_zone_nodes[zone_at((t as Node3D).global_position.z)].append(t)

## The zone whose middle is closest, among those that contain z.
func zone_at(z: float) -> int:
	var best := 0
	var best_d := INF
	for i in _zone_z.size():
		var r := _zone_z[i]
		var d := absf(z - (r.x + r.y) * 0.5) - (r.y - r.x) * 0.5   # < 0 = inside
		if d < best_d:
			best_d = d
			best = i
	return best

func _stream() -> void:
	var z := zone_at(player.global_position.z)
	if z == current_zone:
		return
	current_zone = z
	for i in _zone_nodes.size():
		var on := absi(i - z) <= 1
		for n in _zone_nodes[i]:
			(n as Node3D).visible = on and (not n is ReflectionProbe or GraphicsQuality.reflection_probes_enabled())

# ---------- level markers ----------
func _make_zones() -> void:
	for i in arena_count:
		var m := level.get_node("arena_%02d_zone" % (i + 1)) as Node3D
		var a := Area3D.new()
		a.name = "ZoneArea%d" % (i + 1)
		a.collision_layer = 0
		a.collision_mask = CombatConsts.L_PLAYER_BODY
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		# the empty's scale is the half size; shrink a little so a gate never closes on the player
		bs.size = Vector3(maxf(m.scale.x * 2.0 - 1.0, 1.0), m.scale.y * 2.0, maxf(m.scale.z * 2.0 - 1.0, 1.0))
		cs.shape = bs
		a.add_child(cs)
		a.position = level.to_local(m.global_position)  # set before entering the tree
		level.add_child(a)
		a.body_entered.connect(_on_zone_entered.bind(i))
		zones.append(a)
	var me := level.get_node("mission_end") as Node3D
	end_area = Area3D.new()
	end_area.name = "EndArea"
	end_area.collision_layer = 0
	end_area.collision_mask = CombatConsts.L_PLAYER_BODY
	var ecs := CollisionShape3D.new()
	var ebs := BoxShape3D.new()
	ebs.size = Vector3(5, 3, 4)
	ecs.shape = ebs
	end_area.add_child(ecs)
	end_area.position = level.to_local(me.global_position + Vector3(0, 1.5, 0))
	level.add_child(end_area)
	end_area.body_entered.connect(_on_end_entered)

func _make_lights() -> void:
	for n in level.get_children():
		if not String(n.name).begins_with("light_"):
			continue
		var parts := String(n.name).split("_")
		var col: Color = LIGHT_COLORS.get(parts[1], Color.WHITE)
		var l := OmniLight3D.new()
		l.light_color = col
		l.omni_range = 7.0 if not level is ActLevel else 8.0
		l.light_energy = 1.05 if not level is ActLevel else 1.35
		l.shadow_enabled = false
		level.add_child(l)
		l.global_position = (n as Node3D).global_position

## Height of the level floor under `from` (0 if nothing is below).
func floor_y(from: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 20.0, CombatConsts.L_WORLD)
	var hit := level.get_world_3d().direct_space_state.intersect_ray(q)
	return (hit["position"] as Vector3).y if not hit.is_empty() else 0.0

## Safety net: there is no fall death, so a player who somehow leaves the level is put back at the checkpoint.
func _catch_fall() -> void:
	if player.global_position.y < player.spawn_transform.origin.y - 12.0:
		player.global_transform = player.spawn_transform
		player.velocity = Vector3.ZERO

# ---------- gates ----------
func set_gate(i: int, open: bool, instant: bool = false) -> void:
	if i <= 0 or gate_open[i] == open:
		return
	gate_open[i] = open
	var g := gates[i] as MeshInstance3D
	var body := g.get_child(0) as StaticBody3D
	var y: float = _gate_y[i] + (GATE_RISE if open else 0.0)
	if instant:
		g.position.y = y
		body.collision_layer = 0 if open else CombatConsts.L_WORLD | CameraRig.CAMERA_BLOCK
		return
	if _gate_tw.has(i) and (_gate_tw[i] as Tween).is_valid():
		(_gate_tw[i] as Tween).kill()
	var tw := create_tween()
	_gate_tw[i] = tw
	Sfx.play(self, "gate_up" if open else "gate_down", g.global_position)
	tw.tween_property(g, "position:y", y, GATE_TIME).set_trans(Tween.TRANS_SINE)
	if open:
		tw.tween_callback(func() -> void: body.collision_layer = 0)
	else:
		body.collision_layer = CombatConsts.L_WORLD | CameraRig.CAMERA_BLOCK # solid from the moment it starts to come down

func is_gate_open(i: int) -> bool:
	return gate_open[i]

## Too deep in Debt: he comes early in Arena 3, elsewhere two extra enemies turn up.
func _on_collector_noticed() -> void:
	if state != &"arena" or story.boss_active:
		return
	story.say("debt_cap", false)
	if current_arena == arena_count - 1 and boss_enabled and not story.boss_beaten:
		spawner.stop()
		spawner.clear_all()
		story.start_boss()
		return
	var ms := spawner.markers_for(current_arena)   # spawn points are always open floor; "beside the player" can be a wall
	ms.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return absf(a.global_position.distance_to(player.global_position) - 6.0) < absf(b.global_position.distance_to(player.global_position) - 6.0))
	for i in mini(2, ms.size()):
		spawner.spawn_enemy("clocker", ms[i].global_position)

# ---------- flow ----------
func _on_zone_entered(body: Node3D, arena: int) -> void:
	if body != player or state != &"between" or arena != next_arena or _frames < 3:
		return
	# the physics body can still sit at its old spot for the first step: double-check by maths
	var a := zones[arena]
	var half := (a.get_child(0) as CollisionShape3D).shape.size * 0.5 as Vector3
	var d := (player.global_position - a.global_position).abs()
	if d.x > half.x or d.z > half.z:
		return
	start_arena(arena)

func entry_gate(arena: int) -> int:
	return arena * 2 + 1

## 0 = no exit gate (last arena).
func exit_gate(arena: int) -> int:
	return arena * 2 + 2 if arena < arena_count - 1 else 0

func start_arena(arena: int, first_wave: int = 0) -> void:
	story.clear_extras()   # alley enemies you ran past do not follow through a shut gate
	current_arena = arena
	state = &"arena"
	set_gate(entry_gate(arena), false)
	set_gate(exit_gate(arena), false)
	var gp := (gates[entry_gate(arena)] as Node3D).global_position
	player.spawn_transform = Transform3D(Basis.IDENTITY, Vector3(gp.x, floor_y(Vector3(gp.x, zones[arena].global_position.y, gp.z - 2.5)) + 0.05, gp.z - 2.5))
	if level.has_node("respawn_%02d" % (arena + 1)):
		player.spawn_transform = Transform3D(Basis.IDENTITY, (level.get_node("respawn_%02d" % (arena + 1)) as Node3D).global_position + Vector3(0, 0.05, 0))
	hud.show_banner("THEY FOUND YOU" if arena == 0 else "MORE COLLECTORS", 2.0)
	Music.fight(true)
	if arena == 0:
		Sfx.play(self, "bell", Vector3.INF, -4.0)      # the Tower tells everybody
	arena_started.emit(arena)
	spawner.start_arena(arena, first_wave)

func _on_wave_started(arena: int, wave: int, count: int) -> void:
	if arena == spawner.waves.hold_arena:
		hud.set_wave_text("Block %d" % (arena + 1))
		return
	var total := spawner.waves.wave_count(arena)
	hud.set_wave_text("Round %d of %d     %d left" % [wave + 1, total, count])
	hud.show_banner("ROUND %d OF %d" % [wave + 1, total], 1.5)

func _on_wave_cleared(_arena: int, _wave: int) -> void:
	hud.set_wave_text("")

func _on_arena_finished(arena: int) -> void:
	if pieces.pending(arena) != null:   # the fight is won, but the relay / pod still stands
		hud.set_wave_text("")
		pieces.show_pending(arena)
		return
	Music.fight(false)
	arena_cleared.emit(arena)
	hud.set_wave_text("")
	if arena >= arena_count - 1:
		if boss_enabled and story.boss_beaten == false:
			story.start_boss()
			return
		state = &"final_clear"
		hud.show_banner(story.text.texts.get("final_clear", "ACCOUNT CLOSED"), 4.0)
		return
	state = &"between"
	next_arena = arena + 1
	hud.show_banner("BLOCK CLEAR - MOVE", 3.0)
	set_gate(exit_gate(arena), true)
	set_gate(entry_gate(arena + 1), true)

func _on_end_entered(body: Node3D) -> void:
	if body != player or state != &"final_clear" or _frames < 3 or story.aftermath_pending:
		return   # _physics_process asks again every step, so standing on the exit is enough
	state = &"done"
	if story.wants_ending():
		story.play_ending(_finish)
	else:
		_finish()

func current_grade() -> String:
	return ShopData.grade(elapsed / time_par, StyleMeter.best_rank_index, damage_taken, TimeDebt.debt, deaths)

func _finish() -> void:
	var grade := current_grade()
	var pay := ShopData.payout(loot.bonus(loot.earned), grade, TimeDebt.debt)
	Save.model.chips += pay["total"]
	Save.model.note_borrowed(mission_id, TimeDebt.borrowed)
	Save.model.record_clear(mission_id, grade, elapsed)
	Save.write()
	stats = {"time": elapsed, "rank": StyleMeter.RANKS[StyleMeter.best_rank_index], "damage": damage_taken,
		"grade": grade, "debt": TimeDebt.debt, "chips": pay["total"], "interest": pay["interest"]}
	var secs := int(elapsed)
	Music.fight(false)
	Sfx.play(self, "win")
	hud.hide_banner_now()
	hud.show_clear("JOB DONE        %s\n\nTime taken      %d:%02d\nBest tempo      %s\nDamage taken    %d\nFalls           %d\nDebt left       %.1f s\nBorrowed        %.1f s\nChips            %d  (interest -%d)\nSaved total      %d" % [
		Standing.job(grade), secs / 60, secs % 60, Standing.TEMPO[StyleMeter.best_rank_index], int(damage_taken), deaths, TimeDebt.debt, TimeDebt.borrowed, pay["total"], pay["interest"], Save.model.chips])
	hud.add_clear_button("Return to " + String(Campaign.TOWNS[_home()][0]), _return_to_hub)
	mission_cleared.emit(stats)

## The recovered memory plays once, on the way out of the mission.
func _return_to_hub() -> void:
	hud.hide_clear()
	if story.play_memory(_go_hub):
		return
	_go_hub()

func _go_hub() -> void:
	get_tree().paused = false
	get_tree().root.set_meta("hub_spawn", "from_mission")
	Wipe.go(self, Campaign.TOWNS[_home()][1])

## Which act's music this place has.
func mission_music() -> String:
	return ["market", "market", "tide", "row", "tower"][int(Campaign.ACTS.get(mission_id, 1))]

## The town this mission started from.
func _home() -> String:
	return Campaign.town_of(mission_id)

func _on_hit_landed(_attacker: Node, target: Node, damage: float) -> void:
	if target == player:
		damage_taken += damage
		Sfx.play(self, "hurt")
	elif damage > 6.0 and not is_equal_approx(damage, player.tick_damage):      # the pistol makes its own small noise
		var at := (target as Node3D).global_position if target is Node3D else Vector3.INF
		Sfx.play(self, "heavy" if damage >= 22.0 else ("hit_fist" if player.weapon == &"gauntlets" else "hit"), at)

func _on_player_respawned() -> void:
	if state == &"arena":
		if story.boss_active:
			story.restart_boss()
			return
		hud.show_banner("AGAIN" + ("" if current_arena == spawner.waves.hold_arena else " - ROUND %d" % (maxi(spawner.wave, 0) + 1)), 2.0)
		spawner.restart_wave(1.0)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and state != &"done":
		PauseMenu.open(self)
		return
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_F2:
		get_tree().change_scene_to_file(TRAINING_SCENE)
	elif state == &"done" and k.keycode == KEY_R:
		get_tree().reload_current_scene()

