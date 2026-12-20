extends Node3D
## Night Market hub (Draft 3). H4: level, lights, rain, camera, player. H5: spawn, title card into
## Mission 1, F2 / training door into the training arena. Exit street marker -> FIRST LOAN card -> mission.
## No enemies, no Seconds drain, no lock-on / Overclock / Tick here (player.hub_mode).
const MISSION_SCENE := "res://levels/missions/mission_01.tscn"
const TRAINING_SCENE := "res://levels/test/arena_m1.tscn"
const CARD_HOLD := 1.1          # seconds the FIRST LOAN title card stays before the mission loads
const DOOR_RADIUS := 1.6        # metres (x/z) in front of training_door that starts the training arena
const INTERACT_RANGE := 1.8     # metres: prompt shows only within this distance (H6)
const INTERACT_ARC_DEG := 70.0  # player must face the target within this half-angle
signal interacted(id: StringName)
const LIGHT_COLORS := {"cyan": Color(0.0, 0.85, 1.0), "magenta": Color(1.0, 0.15, 0.7),
	"amber": Color(1.0, 0.6, 0.2), "green": Color(0.3, 1.0, 0.4), "purple": Color(0.62, 0.3, 1.0)}
var level: Node3D
var player: Player
var rig: CameraRig
var _entry: Node3D
var _door: Node3D
var _busy: bool = false        # leaving the hub (title card / scene change in flight)
var interact_targets: Array = []      # [{id, label, node, height}] from add_interact()
var prompt: Label3D
var touch_btn: TouchContextButton
var _prompt_target: Dictionary = {}
var clerk: HubNpc
var _shop_open: bool = false

func _ready() -> void:
	level = $Level
	player = $Player
	rig = $CameraRig
	CameraRig.setup_level_layers(level)
	CameraRig.setup_level_fade(level)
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
	_make_prompt()
	_register_interacts()
	_spawn_clerk()
	interacted.connect(_on_interacted)
	GameState.set_state(&"hub")

## One OmniLight3D per light_<colour>_NN marker: colour from the name, energy 2.5, range 11, no shadows.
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
	if _busy or player == null:
		return
	_update_interact()
	var p := player.global_position
	# mission_01_entry is a cube marker: its scale is the half size (3.5 x 1.5 x 1.5)
	if _entry != null:
		var d := p - _entry.global_position
		if absf(d.x) <= _entry.scale.x and absf(d.z) <= _entry.scale.z:
			_play_title_card("FIRST LOAN", MISSION_SCENE)
			return
	if _door != null:
		var dd := p - _door.global_position
		if Vector2(dd.x, dd.z).length() <= DOOR_RADIUS:
			_leave(TRAINING_SCENE)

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
	prompt.font_size = 42
	prompt.outline_size = 14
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
	add_interact(&"mara", "Mara", level.get_node_or_null("npc_mara"), 2.0)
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
	if id == &"shop":
		_open_shop()

# ---------- Pawn & Seconds shop (H8) ----------
## Clerk: citizen_b at shop_clerk, darker `_body` tint, idle, faces the player when the shop opens.
func _spawn_clerk() -> void:
	var m := level.get_node_or_null("shop_clerk") as Node3D
	if m == null:
		return
	clerk = HubNpc.spawn("citizen_b")
	add_child(clerk)
	clerk.global_position = m.global_position
	clerk.tint_body(Color(0.58, 0.56, 0.64))
	clerk.face_point(m.global_position + Vector3(0, 0, 1))

## Shop UI pauses the world; the shop screen itself still takes input (process_mode = ALWAYS).
func _open_shop() -> void:
	if _shop_open:
		return
	_shop_open = true
	_set_prompt({})
	if clerk != null:
		clerk.face_point(player.global_position)
	get_tree().paused = true
	var shop := Shop.open(self)
	shop.closed.connect(func() -> void:
		_shop_open = false
		get_tree().paused = false)
