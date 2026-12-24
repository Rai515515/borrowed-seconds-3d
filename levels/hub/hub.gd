extends Node3D
## Night Market hub (Draft 3). H4: level, lights, rain, camera, player. H5: spawn, title card into
## Mission 1, F2 / training door into the training arena. H6: interact prompt. H8: shop + clerk.
## H9: mission board, objective, floor arrow, board slot labels. H10: Overtime gate + counter.
## H11: Debt clock tower screen (SubViewport 256x384 -> hub_display albedo + emission).
## H12: Mara story lines (HubStory + hub_story.tres) via the typewriter subtitle. A4: Mara v2 hologram at npc_mara.
## H13: Ito at the noodle stall (idle, talk lines, one free Patch Kit after the first clear).
## H14: crowd (citizen_a/b at npc_crowd_01..06, idle variety + tints; two walkers; not hittable).
## No enemies, no Seconds drain, no lock-on / Overclock / Tick here (player.hub_mode).
const MISSION_SCENE := "res://levels/missions/mission_%02d.tscn"
const OVERTIME_SCENE := "res://levels/overtime/overtime.tscn"
const TRAINING_SCENE := "res://levels/test/arena_m1.tscn"
const CARD_HOLD := 1.1          # seconds the FIRST LOAN title card stays before the mission loads
const DOOR_RADIUS := 1.6        # metres (x/z) in front of training_door that starts the training arena
const INTERACT_RANGE := 1.8     # metres: prompt shows only within this distance (H6)
const INTERACT_ARC_DEG := 70.0  # player must face the target within this half-angle
const GATE_RISE := 3.8          # metres the Overtime shutter rises when it unlocks
const GATE_TIME := 0.9          # seconds of the rise
const HUB_TEXT: StoryData = preload("res://data/story/hub_story.tres")
const CROWD_KINDS: Array[String] = ["citizen_a", "citizen_c", "citizen_d", "citizen_b", "citizen_d", "citizen_a"]
const CROWD_TINTS: Array[Color] = [Color(1.0, 0.92, 0.84), Color(0.74, 0.8, 0.95), Color(0.86, 1.0, 0.88),
	Color(1.0, 0.82, 0.9), Color(0.92, 0.92, 0.92), Color(0.76, 0.74, 0.82)]
const CROWD_BOB_SPEED: Array[float] = [1.5, 1.1, 1.8, 1.3, 1.6, 0.9]
const CROWD_BOB_AMP: Array[float] = [0.012, 0.02, 0.01, 0.016, 0.011, 0.022]
const CROWD_PHASE: Array[float] = [0.0, 1.3, 2.4, 0.7, 3.1, 4.2]
## Walkers: npc_crowd_01 and npc_crowd_05, short loops on open floor away from shop, board and exit.
const WALKERS := {
	1: [Vector3(-9.5, 0, -8.0), Vector3(-9.5, 0, -11.0)],
	5: [Vector3(4.6, 0, 10.0), Vector3(7.4, 0, 10.0)],
}
signal interacted(id: StringName)
const LIGHT_COLORS := {"cyan": Color(0.0, 0.85, 1.0), "magenta": Color(1.0, 0.15, 0.7),
	"amber": Color(1.0, 0.6, 0.2), "green": Color(0.3, 1.0, 0.4), "purple": Color(0.62, 0.3, 1.0)}
@export var town_id: String = "market"
var people: TownsPeople
var level: Node3D
var player: Player
var rig: CameraRig
var _entry: Node3D
var _door: Node3D
var mission: int = 1           # what the south arch leads to: the pick from the board, else the first uncleared one
var _busy: bool = false        # leaving the hub (title card / scene change in flight)
var interact_targets: Array = []      # [{id, label, node, height}] from add_interact()
var prompt: Label3D
var touch_btn: TouchContextButton
var _prompt_target: Dictionary = {}
var clerk: HubNpc
var hub_ui: HubUi
var arrow: MeshInstance3D
var objective: String = ""
var board_labels: Array[Label3D] = []
var gate: MeshInstance3D
var gate_body: StaticBody3D
var debt_view: SubViewport
var debt_screen: DebtScreen
var display_mat: StandardMaterial3D
var story: HubStory
var ito: HubNpc
var mara: HubMara
var crowd: Array[HubNpc] = []
var _beating: bool = false      # Overtime rise camera beat playing
var _ui_open: bool = false

func _ready() -> void:
	level = $Level
	player = $Player
	rig = $CameraRig
	CameraRig.setup_level_layers(level)
	CameraRig.setup_level_fade(level)
	_market_changes()
	_make_lights()
	_entry = level.get_node_or_null("mission_01_entry") as Node3D
	_door = level.get_node_or_null("training_door") as Node3D
	# "Return to the Night Market" sets hub_spawn = from_mission before it changes scene
	var from_mission := String(get_tree().root.get_meta("hub_spawn", "")) == "from_mission"
	if get_tree().root.has_meta("hub_spawn"):
		get_tree().root.remove_meta("hub_spawn")
	var sp := level.get_node("spawn_player_from_mission" if from_mission else "spawn_player") as Node3D
	player.global_position = sp.global_position + Vector3(0, 0.05, 0)
	player.spawn_transform = player.global_transform
	player.hub_mode = true
	rig.target = player
	rig.global_position = player.global_position + Vector3(0, rig.pivot_height, 0)
	Save.model.town = town_id
	mission = next_mission_here()
	_make_prompt()
	_register_interacts()
	_make_shop_blocker()
	_spawn_clerk()
	_spawn_mara()
	_spawn_ito()
	_spawn_crowd()
	_make_board_labels()
	_make_arrow()
	hub_ui = HubUi.new()
	add_child(hub_ui)
	people = TownsPeople.new()
	people.name = "People"
	add_child(people)
	people.setup(self, town_id)
	_setup_overtime()
	_setup_debt_display()
	story = HubStory.new()
	story.name = "Story"
	add_child(story)
	story.setup(self)
	_point_to_next()
	interacted.connect(_on_interacted)
	GameState.set_state(&"hub")

## One OmniLight3D per light_<colour>_NN marker: colour from the name, energy 2.5, range 11, no shadows.
## The market remembers what happened (order book 7.6): lanterns, wanted posters, repossession tape, the night of the
## foreclosure. The bad things go away again.
func _market_changes() -> void:
	if town_id != "market" or not Save.model.cleared("1"):
		return
	var set_node := (load("res://assets/models/hub/bs3d_prop_hub_changes.glb") as PackedScene).instantiate() as Node3D
	set_node.name = "market_changes"
	var closed: bool = Save.model.cleared("10") and not Save.model.cleared("4")
	var show := {"hub_after_m1": true, "hub_after_m2": Save.model.cleared("2") and not Save.model.cleared("4"),
		"hub_after_m3": Save.model.cleared("3") and not Save.model.cleared("4"), "hub_after_m4": closed}
	for n in show:
		var c := set_node.get_node_or_null(n) as Node3D
		if c != null and not show[n]:
			c.free()
	add_child(set_node)
	CameraRig.setup_level_fade(set_node)

func _make_lights() -> void:
	for n in level.get_children():
		if not String(n.name).begins_with("light_"):
			continue
		var parts := String(n.name).split("_")
		var col: Color = LIGHT_COLORS.get(parts[1], Color.WHITE)
		var l := OmniLight3D.new()
		l.name = "Omni_" + String(n.name)
		l.light_color = col
		l.light_energy = 2.5
		l.omni_range = 11.0
		l.shadow_enabled = false
		level.add_child(l)
		l.global_position = (n as Node3D).global_position

func _physics_process(_delta: float) -> void:
	if _busy or _beating or player == null:
		return
	_update_interact()
	_update_arrow()
	story.tick(_delta)
	var p := player.global_position
	# walking into the exit street (before Mission 1): Mara's line, once
	if _entry != null and p.distance_to(_entry.global_position) < 8.5 and not Save.model.talked("hub_before_m%d" % mission):
		story.say_before(mission)
	# mission_01_entry is a cube marker: its scale is the half size (3.5 x 1.5 x 1.5)
	if _entry != null:
		var d := p - _entry.global_position
		if absf(d.x) <= _entry.scale.x and absf(d.z) <= _entry.scale.z:
			if not Save.model.unlocked(mission):
				return
			_play_title_card(_act_line() + (HUB_TEXT.texts["replay"] + "\n" if Save.model.ending != "" else "") + HUB_TEXT.texts["mission_%d" % mission], MISSION_SCENE % mission)
			return
	if _door != null:
		var dd := p - _door.global_position
		if Vector2(dd.x, dd.z).length() <= DOOR_RADIUS:
			_leave(TRAINING_SCENE)

## What this town's arch leads to: its first open mission without a clear, else the newest one it has.
func next_mission_here() -> int:
	var best: String = Campaign.missions_of(town_id)[0]
	for id in Campaign.missions_of(town_id):
		if Save.model.unlocked(id):
			best = id
			if not Save.model.cleared(id):
				break
	return int(best)

## The act's name above the title, before the first mission of an act.
func _act_line() -> String:
	var id := str(mission)
	var act: int = Campaign.ACTS[id]
	var before := Campaign.before(id)
	return Campaign.ACT_NAMES[act] + "\n" if before == "" or Campaign.ACTS[before] != act else ""

## The story has moved to another town: say so in the objective line.
func _point_to_next() -> void:
	var next := Campaign.town_of(Campaign.next_mission())
	if Save.model.ending == "" and next != town_id and Campaign.town_open(next):
		objective = (HUB_TEXT.objectives["travel"] as String).replace("{TOWN}", Campaign.TOWNS[next][0])
		hub_ui.set_objective(objective)

## Floor height at x, z (towns have steps; the market is flat).
func ground_y(x: float, z: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 6.0, z), Vector3(x, -4.0, z), CombatConsts.L_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if level.has_method("top_at"):
		return level.top_at(x, -z)
	return (hit["position"] as Vector3).y if not hit.is_empty() and (hit["position"] as Vector3).y < 0.5 else 0.0

func open_store(which: String) -> void:
	if _ui_open:
		return
	_begin_ui()
	Shop.open(self, which).closed.connect(_end_ui)

func open_travel() -> void:
	if _ui_open:
		return
	_begin_ui()
	var t := TravelPanel.open(self, town_id)
	t.closed.connect(_end_ui)
	t.picked.connect(func(id: String) -> void: _play_title_card(Campaign.TOWNS[id][0], Campaign.TOWNS[id][1]))

func ask(text: String, yes: String, then: Callable) -> void:
	if _ui_open:
		return
	_begin_ui()
	var info := InfoPanel.open(self, text, yes)
	info.closed.connect(_end_ui)
	info.accepted.connect(then)

func start_job(id: String) -> void:
	get_tree().root.set_meta("job_id", id)
	get_tree().root.set_meta("job_town", Jobs.LIST[id]["town"])
	_play_title_card("SIDE JOB\n" + String(Jobs.LIST[id]["name"]), "res://levels/missions/job.tscn")

func toast(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 34)
	l.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.offset_top = 150
	hub_ui.add_child(l)
	Sfx.play(self, "pickup")
	var tw := create_tween()
	tw.tween_interval(1.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)

func _leave(next_scene: String) -> void:
	if _busy:
		return
	_busy = true
	_set_prompt({})
	get_tree().change_scene_to_file(next_scene)

## Short title card (dark cover + big name) that fades in, holds, then loads the next scene.
func _play_title_card(title: String, next_scene: String) -> void:
	if _busy:
		return
	_busy = true
	_set_prompt({})
	var cl := CanvasLayer.new()
	cl.layer = 50
	add_child(cl)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.05, 0.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(bg)
	var lbl := Label.new()
	lbl.text = title
	lbl.add_theme_font_size_override("font_size", 76)
	lbl.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	lbl.add_theme_constant_override("outline_size", 8)
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.set_anchors_preset(Control.PRESET_CENTER)
	lbl.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lbl.grow_vertical = Control.GROW_DIRECTION_BOTH
	lbl.modulate.a = 0.0
	cl.add_child(lbl)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(bg, "color:a", 1.0, 0.35)
	tw.tween_property(lbl, "modulate:a", 1.0, 0.45).set_delay(0.25)
	tw.chain().tween_interval(CARD_HOLD)
	tw.chain().tween_callback(func() -> void: get_tree().change_scene_to_file(next_scene))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not _busy and not _ui_open and not _beating:
		get_viewport().set_input_as_handled()
		PauseMenu.open(self)
		return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_try_interact()
		return
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_F2:
		_leave(TRAINING_SCENE)

# ---------- interact (H6) ----------
func _make_prompt() -> void:
	prompt = Label3D.new()
	prompt.name = "InteractPrompt"
	prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt.no_depth_test = true
	prompt.fixed_size = true
	prompt.font_size = 30
	prompt.outline_size = 10
	prompt.pixel_size = 0.0022
	prompt.modulate = Color(1.0, 0.95, 0.7)
	prompt.outline_modulate = Color(0, 0, 0, 0.95)
	prompt.visible = false
	add_child(prompt)
	touch_btn = TouchContextButton.new()
	add_child(touch_btn)
	touch_btn.pressed.connect(_try_interact)

func _register_interacts() -> void:
	add_interact(&"shop", "Pawn & Seconds", level.get_node_or_null("shop_counter"), 1.7)
	add_interact(&"board", "Mission Board", level.get_node_or_null("board_interact"), 2.4)
	add_interact(&"overtime", "Overtime", level.get_node_or_null("overtime_interact"), 2.0)
	if HubStory.mara_here():
		add_interact(&"mara", "Mara", level.get_node_or_null("npc_mara"), 2.7)
	add_interact(&"ito", "Ito", level.get_node_or_null("npc_ito"), 2.0)

## Add a hub interact target: prompt floats at node + height when the player is within 1.8 m and facing it.
func add_interact(id: StringName, label: String, node: Node3D, height: float = 1.8) -> void:
	if node == null:
		return
	interact_targets.append({"id": id, "label": label, "node": node, "height": height})

func _update_interact() -> void:
	var p := player.global_position
	var face := Vector2(player.facing.x, player.facing.z)
	var best: Dictionary = {}
	var best_d := INTERACT_RANGE
	if face.length_squared() > 0.0001:
		face = face.normalized()
		var min_dot := cos(deg_to_rad(INTERACT_ARC_DEG))
		for t in interact_targets:
			var n := t["node"] as Node3D
			if n == null or not is_instance_valid(n):
				continue
			var tp := n.global_position
			var dxz := Vector2(tp.x - p.x, tp.z - p.z)
			var dist := dxz.length()
			if dist > best_d:
				continue
			if dist > 0.05 and face.dot(dxz / dist) < min_dot:
				continue
			best_d = dist
			best = t
	_set_prompt(best)

func _set_prompt(t: Dictionary) -> void:
	if t.is_empty():
		if not _prompt_target.is_empty() or prompt.visible:
			_prompt_target = {}
			prompt.visible = false
			touch_btn.hide_prompt()
		return
	if _prompt_target.get("id") == t.get("id"):
		return
	_prompt_target = t
	var n := t["node"] as Node3D
	prompt.text = "E  " + String(t["label"])
	prompt.global_position = n.global_position + Vector3(0, float(t["height"]), 0)
	prompt.visible = true
	touch_btn.show_prompt(String(t["label"]))

func _try_interact() -> void:
	if _busy or _prompt_target.is_empty():
		return
	interacted.emit(_prompt_target["id"])

func _on_interacted(id: StringName) -> void:
	if String(id).begins_with("npc_"):
		people.talk(String(id).trim_prefix("npc_"))
		return
	match id:
		&"shop":
			_open_shop()
		&"board":
			_open_board()
		&"overtime":
			_open_overtime()
		&"mara":
			story.on_mara_talk()
		&"ito":
			if not people_job("ito"):
				var regular: bool = Save.model.talked("ito_thanks")
				story.on_ito_talk()
				if regular:
					open_store("noodles")

## Ito is part of the old market, but he hands out jobs like everybody else.
func people_job(who: String) -> bool:
	people.info[who] = {"id": who, "name": who.capitalize(), "lines": {}, "store": "noodles"}
	var did := people._job(who)
	people.refresh()
	return did

# ---------- Pawn & Seconds shop (H8) ----------
## Invisible wall at the counter front + floor slab under the stall: the glb has no floor/collision
## under the stall (floor ends at z ~ -13.99), so walking north past shop_counter dropped the player
## out of the world (found while filming H18; 21 floor gaps re-found by sim_floor in step FLOOR CHECK).
func _make_shop_blocker() -> void:
	var m := level.get_node_or_null("shop_counter") as Node3D
	if m == null:
		return
	var body := StaticBody3D.new()
	body.name = "ShopBlocker"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8.4, 2.4, 0.3)   # spans the full opening between the stall walls
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	body.global_position = Vector3(m.global_position.x, 1.2, m.global_position.z + 1.05)
	body.set_meta("hub_fixed", true)
	# floor slab in front of the stall: top at y = 0, z -18.0..-13.9, x -5..5 (overlaps the level floor)
	var slab := StaticBody3D.new()
	slab.name = "ShopFloor"
	var sshape := CollisionShape3D.new()
	var sbox := BoxShape3D.new()
	sbox.size = Vector3(10.0, 0.4, 4.2)
	sshape.shape = sbox
	slab.add_child(sshape)
	add_child(slab)
	slab.global_position = Vector3(m.global_position.x, -0.2, m.global_position.z - 0.3)
	slab.set_meta("hub_fixed", true)

## Clerk: citizen_b at shop_clerk, darker `_body` tint, idle, faces the player when the shop opens.
func _spawn_clerk() -> void:
	var m := level.get_node_or_null("shop_clerk") as Node3D
	if m == null:
		return
	clerk = HubNpc.spawn("citizen_b", "clerk")
	add_child(clerk)
	clerk.global_position = m.global_position
	clerk.face_point(m.global_position + Vector3(0, 0, 1))

## Modal hub screens (shop, board) pause the world; the screen itself takes input (process_mode = ALWAYS).
func _begin_ui() -> void:
	_ui_open = true
	_set_prompt({})
	get_tree().paused = true

func _end_ui() -> void:
	_ui_open = false
	get_tree().paused = false

func _open_shop() -> void:
	if _ui_open:
		return
	_begin_ui()
	if clerk != null:
		clerk.face_point(player.global_position)
	var shop := Shop.open(self)
	shop.closed.connect(_end_ui)

# ---------- crowd (H14) ----------
## 6 citizens: idle variety (bob speed/amp/phase, body tints); #01 and #05 walk a short loop.
func _spawn_crowd() -> void:
	crowd.clear()
	for i in range(1, 7):
		var m := level.get_node_or_null("npc_crowd_%02d" % i) as Node3D
		if m == null:
			continue
		var n := HubNpc.spawn(CROWD_KINDS[i - 1])
		add_child(n)
		n.global_position = m.global_position
		n.tint_body(CROWD_TINTS[i - 1])
		n.bob_speed = CROWD_BOB_SPEED[i - 1]
		n.bob_amp = CROWD_BOB_AMP[i - 1]
		n.phase = CROWD_PHASE[i - 1]
		if WALKERS.has(i):
			var pts: Array = WALKERS[i]
			n.set_walk_loop(pts[0], pts[1], 0.27 * i, 1.2)
			n.bob_amp = 0.02
			n.bob_speed = 5.0
		else:
			n.rotation.y = m.rotation.y + PI   # marker forward is -Z; our models face +Z
		crowd.append(n)

# ---------- Mara hologram (A4) ----------
## Mara v2 at npc_mara: hologram shader, Idle 0.6x, slow bob, faces the player within 6 m;
## steady / flicker / silent state comes from TimeDebt.debt (HubMara).
func _spawn_mara() -> void:
	var m := level.get_node_or_null("npc_mara") as Node3D
	if m == null or not HubStory.mara_here():
		return
	mara = HubMara.new()
	mara.name = "MaraHolo"
	add_child(mara)
	mara.global_position = m.global_position
	mara.facing_target = Vector3(0, m.global_position.y, 0)
	mara.setup()

# ---------- Ito at the noodle stall (H13) ----------
func _spawn_ito() -> void:
	var m := level.get_node_or_null("npc_ito") as Node3D
	if m == null:
		return
	ito = HubNpc.spawn("ito")
	add_child(ito)
	ito.global_position = m.global_position
	ito.face_point(Vector3(0, 0, 0))

# ---------- mission board (H9) ----------
func _open_board() -> void:
	if _ui_open:
		return
	_begin_ui()
	var board := MissionBoard.open(self, town_id)
	board.closed.connect(_end_ui)
	board.head_out.connect(_on_head_out)

## "Head out": objective + floor arrow toward the exit street; no teleport.
func _on_head_out(picked: int) -> void:
	mission = picked
	objective = HUB_TEXT.objectives["head_out"]
	hub_ui.set_objective(objective)
	_set_prompt({})
	story.say_before(mission)
	if arrow != null:
		arrow.visible = true
	_update_arrow()

func _make_board_labels() -> void:
	var m: SaveModel = Save.model
	var mine := Campaign.missions_of(town_id)
	for i in range(1, mini(mine.size(), 5) + 1):
		var id: String = mine[i - 1]
		var slot := level.get_node_or_null("board_slot_%d" % i) as Node3D
		if slot == null:
			continue
		var l := Label3D.new()
		l.name = "BoardSlotLabel%d" % i
		level.add_child(l)
		l.global_position = slot.global_position + slot.global_transform.basis.z * 0.04
		l.global_rotation = slot.global_rotation
		var rank := m.best_rank_of(id)
		l.text = "%d\n%s" % [Campaign.number(id), rank if rank != "" else "--"]
		l.font_size = 48
		l.pixel_size = 0.004
		l.outline_size = 12
		l.outline_modulate = Color(0, 0, 0, 0.95)
		l.modulate = Color(1.0, 0.85, 0.35) if m.unlocked(id) else Color(0.62, 0.62, 0.72)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		board_labels.append(l)

## Flat amber arrow on the floor, 2.2 m ahead of the player, pointing at mission_01_entry.
func _make_arrow() -> void:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in 64:
		var fy := (y + 0.5) / 64.0   # image top = arrow head = quad +Y (points along -Z before yaw)
		for x in 64:
			var fx := (x + 0.5) / 64.0 - 0.5
			var w := -1.0
			if fy >= 0.05 and fy < 0.50:
				w = 0.42 * (fy - 0.05) / 0.45
			elif fy >= 0.50 and fy <= 0.95:
				w = 0.15
			if w >= 0.0 and absf(fx) <= w:
				img.set_pixel(x, y, Color(1, 1, 1, 1))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.albedo_color = Color(1.0, 0.82, 0.3)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.7, 0.2)
	mat.emission_energy_multiplier = 2.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var qm := QuadMesh.new()
	qm.size = Vector2(0.9, 1.2)
	qm.material = mat
	arrow = MeshInstance3D.new()
	arrow.name = "FloorArrow"
	arrow.mesh = qm
	arrow.visible = false
	add_child(arrow)

func _update_arrow() -> void:
	if arrow == null or not arrow.visible or player == null or _entry == null:
		return
	var d := _entry.global_position - player.global_position
	d.y = 0
	if d.length() < 0.4:
		return
	var dir := d.normalized()
	arrow.global_position = player.global_position + dir * 2.2 + Vector3(0, 0.07, 0)
	arrow.rotation = Vector3(-PI / 2, atan2(-dir.x, -dir.z), 0)

# ---------- Overtime gate (H10) ----------
## Closed until missions_cleared >= 1. Then it rises once with a short camera beat + a Mara line
## (flag talked "overtime_seen" so later visits start open without the beat).
func _setup_overtime() -> void:
	gate = level.get_node_or_null("gate_overtime") as MeshInstance3D
	if gate != null and gate.get_child_count() > 0:
		gate_body = gate.get_child(0) as StaticBody3D
	_make_overtime_counter()
	if gate == null:
		return
	if Save.model.talked("overtime_seen"):
		_set_gate_open_instant()
	elif Save.model.missions_cleared >= 1:
		_play_overtime_rise.call_deferred()

func _set_gate_open_instant() -> void:
	gate.position.y = GATE_RISE
	if gate_body != null:
		gate_body.collision_layer = 0

## Best-floor counter over the gate.
func _make_overtime_counter() -> void:
	var m := level.get_node_or_null("overtime_counter") as Node3D
	if m == null:
		return
	var l := Label3D.new()
	l.name = "OvertimeCounterLabel"
	level.add_child(l)
	l.global_position = m.global_position + m.global_transform.basis.z * 0.04
	l.global_rotation = m.global_rotation
	l.text = "BEST FLOOR\n%d" % Save.model.best_floor
	l.font_size = 48
	l.pixel_size = 0.004
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0, 0.95)
	l.modulate = Color(1.0, 0.45, 0.7)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _play_overtime_rise() -> void:
	if gate == null or _beating:
		return
	_beating = true
	_set_prompt({})
	if player != null:
		player.set_frozen(true)
	var cam := Camera3D.new()
	cam.name = "BeatCam"
	cam.fov = 60.0
	add_child(cam)
	cam.look_at_from_position(Vector3(-7.5, 1.9, 0.0), Vector3(-14.0, 1.7, 0.0), Vector3.UP)
	cam.current = true
	hub_ui.say(HUB_TEXT.lines["overtime_open"])
	var tw := create_tween()
	tw.tween_interval(0.3)
	tw.tween_property(gate, "position:y", GATE_RISE, GATE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		if gate_body != null:
			gate_body.collision_layer = 0)
	tw.tween_interval(0.6)
	tw.tween_callback(_end_overtime_rise)

func _end_overtime_rise() -> void:
	_beating = false
	if rig != null and rig.cam != null:
		rig.cam.current = true
	var bc := get_node_or_null("BeatCam")
	if bc != null:
		bc.queue_free()
	if player != null:
		player.set_frozen(false)
	Save.model.mark_talked("overtime_seen")
	Save.write()

func _open_overtime() -> void:
	if _ui_open:
		return
	_begin_ui()
	var info := InfoPanel.open(self, HUB_TEXT.texts["overtime_panel"], "Enter the pit")
	info.closed.connect(_end_ui)
	info.accepted.connect(func() -> void: _play_title_card("OVERTIME", OVERTIME_SCENE))

# ---------- Debt clock tower display (H11) ----------
## SubViewport 256x384 Control -> texture on the `hub_display` material (albedo + emission) of debt_display.
func _setup_debt_display() -> void:
	var d := level.get_node_or_null("debt_display") as MeshInstance3D
	if d == null or d.mesh == null or d.mesh.get_surface_count() == 0:
		return
	debt_view = SubViewport.new()
	debt_view.name = "DebtViewport"
	debt_view.size = Vector2i(256, 384)
	debt_view.disable_3d = true
	debt_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(debt_view)
	debt_screen = DebtScreen.new()
	debt_screen.name = "DebtScreen"
	debt_view.add_child(debt_screen)
	var tex := debt_view.get_texture()
	var base := d.mesh.surface_get_material(0) as StandardMaterial3D
	display_mat = base.duplicate() as StandardMaterial3D
	display_mat.albedo_texture = tex
	display_mat.albedo_color = Color.WHITE
	display_mat.emission_enabled = true
	display_mat.emission = Color.WHITE
	display_mat.emission_texture = tex
	display_mat.emission_energy_multiplier = 1.6
	d.set_surface_override_material(0, display_mat)
