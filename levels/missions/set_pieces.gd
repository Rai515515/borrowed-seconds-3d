class_name SetPieces
extends Node
## Everything in a mission that is not a fight: relays to destroy, pods to open, cracked walls, time gates, Chip caches,
## the Gauntlets on their pedestal, walls that move with Debt, alley ambushes and the tower lift.
## All of it comes from marker names in the level (order book 9.x), so a level without markers simply has none.
const CACHE_CHIPS := 300
## What lies in the hidden boxes besides Chips: small things that turn out to matter.
const KEEPSAKES := {
	"2": [["", "Under the Chips: a broken umbrella. A tag says \"Dexter owes me one of these. M.\""]],
	"3": [["", "Under the Chips: a child's drawing of a noodle stall. Two bowls on the counter, and nobody sitting at one of them."]],
	"6": [["", "Under the Chips: a crew list. Every name is crossed out, and every line says \"refused to sail\"."]],
	"8": [["", "Under the Chips: a tape with your sister's voice on it, cut up into single words."]],
	"9": [["", "Under the Chips: your old library card. Eleven books overdue. All of them about clocks."]],
	"10": [["", "Under the Chips: half a kite. The other half must be somewhere."]],
	"4": [["", "Under the Chips: the other half of a kite. \"Property of Orin, age 11.\""]],
}
const LID_OPEN := -1.9
const SHIFT_AT := 5.0          # Debt that moves the walls, and the lower value that lets them go back
const SHIFT_BACK_AT := 3.0
const SHIFT_SPEED := 3.0
const LIFT_S := 9.0
var mc: MissionController
var targets: Array[MissionTarget] = []    # relays and pods: an arena stays shut until its own are broken
var walls: Array[MissionTarget] = []
var gates: Array[TimeGate] = []
var caches: Dictionary = {}               # node -> save flag
var shift: Array = []                     # [node, closed position, open position]
var shifted: bool = false
var _shift_t: float = 0.0
var pedestal: Node3D
var freed: Array[Node3D] = []
var ambushed: Dictionary = {}
var lift_state: int = 0                   # 0 waiting, 1 riding, 2 done
var _lift_t: float = 0.0
var _bands: Array[MeshInstance3D] = []

func setup(controller: MissionController) -> void:
	mc = controller
	for n in mc.level.get_children():
		var id := String(n.name)
		if id.begins_with("relay_"):
			_add_target("relay", n)
		elif id.begins_with("pod_"):
			var t := _add_target("pod", n)
			_lock_in(t, id == "pod_02")
		elif id.begins_with("breakwall_"):
			walls.append(MissionTarget.make("wall", mc.level, n))
		elif id.begins_with("timegate_"):
			var g := TimeGate.new()
			mc.level.add_child(g)
			g.global_position = (n as Node3D).global_position
			g.rotation.y = (n as Node3D).rotation.y
			g.player = mc.player
			g.refused.connect(func() -> void: mc.story.say("timegate", false))
			gates.append(g)
		elif id.begins_with("cache_"):
			_add_cache(n, "secret_m%s_%s" % [mc.mission_id, id])
		elif id == "gauntlet_pickup":
			_add_pedestal(n)
		elif id.begins_with("shift_wall_") and not id.ends_with("_open"):
			var open := mc.level.get_node(id.trim_suffix("-col") + "_open") as Node3D
			shift.append([n, (n as Node3D).global_position, open.global_position])

# ---------- relays and pods ----------
func _add_target(kind: String, at: Node3D) -> MissionTarget:
	# relays and filing machines are the clock cabinets; a crane motor, a pump and a power box are not
	var t := MissionTarget.make(kind, mc.level, at, kind == "relay" and mc.mission_id in ["6", "8", "10"])
	t.broken.connect(_on_broken)
	targets.append(t)
	return t

func arena_of(n: Node3D) -> int:
	for i in mc.zones.size():
		var z := mc.zones[i]
		var half := ((z.get_child(0) as CollisionShape3D).shape as BoxShape3D).size * 0.5
		if absf(n.global_position.z - z.global_position.z) <= half.z + 3.0:
			return i
	return -1

## A relay / pod of this arena that is still standing, or null.
func pending(arena: int) -> MissionTarget:
	for t in targets:
		if t.is_alive() and arena_of(t) == arena:
			return t
	return null

func show_pending(arena: int) -> void:
	var t := pending(arena)
	mc.story.objective(t.kind)
	mc.story.say(t.kind + "_left")

func _on_broken(t: MissionTarget) -> void:
	var left := targets.filter(func(x: MissionTarget) -> bool: return x.is_alive()).size()
	var root := get_tree().current_scene
	var word: String = mc.story.text.texts.get("relay_word", "RELAY")
	PopText.spawn(root, t.global_position + Vector3(0, 2.8, 0), "%s DOWN  %d / %d" % [word, targets.size() - left, targets.size()] if t.kind == "relay" else mc.story.text.texts.get("pod_word", "FREED"), Color(0.4, 1.0, 0.9))
	mc.story.say("%s_%d" % [t.kind, targets.size() - left])
	StyleMeter.add_bonus(60.0)
	if t.inside != null:
		freed.append(t.inside)
		(t.inside as HubNpc).play_clip(&"Idle_Talking")
	# the waves of this arena may already be over: then this was the last thing holding the gate
	if mc.state == &"arena" and mc.current_arena == arena_of(t) and not mc.spawner.running and pending(mc.current_arena) == null:
		mc._on_arena_finished(mc.current_arena)

func _lock_in(t: MissionTarget, child: bool) -> void:
	var family := mc.mission_id == "3"
	child = child and family
	var npc := HubNpc.spawn("citizen_a" if child else "citizen_b", ("child" if child else "wife") if family else "cap")
	t.add_child(npc)
	npc.scale = Vector3.ONE * (0.68 if child else 0.95)
	npc.position.y = 0.26
	npc.play_clip(&"Crouch_Idle")
	t.inside = npc

# ---------- secrets ----------
func _box(parent: Node3D, size: Vector3, pos: Vector3, col: Color, glow: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = glow > 0.0
	m.emission = col
	m.emission_energy_multiplier = glow
	bm.material = m
	mi.mesh = bm
	parent.add_child(mi)
	mi.position = pos
	return mi

func _add_cache(at: Node3D, flag: String) -> void:
	var c := Node3D.new()
	mc.level.add_child(c)
	c.global_position = at.global_position
	var taken := Save.model.talked(flag)
	var box := (load("res://assets/models/props/bs3d_prop_chip_cache.glb") as PackedScene).instantiate() as Node3D
	c.add_child(box)
	if taken:
		(box.find_child("cache_lid", true, false) as Node3D).rotation.x = LID_OPEN
	if not taken:
		caches[c] = flag

func _add_pedestal(at: Node3D) -> void:
	if Save.model.owns("gauntlets") and Save.model.owns("rewind_dash"):
		return
	pedestal = Node3D.new()
	mc.level.add_child(pedestal)
	pedestal.global_position = at.global_position
	var pair := (load(HandGear.GAUNTLETS) as PackedScene).instantiate()
	for s in ["R", "L"]:
		var fist := pair.find_child("gauntlet_hand_" + s, true, false) as Node3D
		pair.remove_child(fist)
		fist.owner = null
		pedestal.add_child(fist)
		fist.position = Vector3(-0.2 if s == "R" else 0.2, 0.35, 0)
	pair.free()
	_box(pedestal, Vector3(0.7, 0.04, 0.7), Vector3(0, 0.05, 0), Color(1.0, 0.7, 0.2), 2.0)

func take_gauntlets() -> void:
	if is_instance_valid(pedestal):
		pedestal.queue_free()
	pedestal = null
	Save.model.moves["gauntlets"] = true
	Save.model.moves["rewind_dash"] = true
	Save.write()
	mc.player.set_weapon(&"gauntlets")
	mc.hud.show_banner("DEBT GAUNTLETS + REWIND DASH", 3.0)
	mc.story.say("gauntlets")
	Sfx.play(get_tree().current_scene, "pickup")

func _physics_process(delta: float) -> void:
	if mc == null or mc.player == null:
		return
	var p := mc.player.global_position
	for c in caches.keys():
		if p.distance_to((c as Node3D).global_position) < 1.6:
			Save.model.mark_talked(caches[c])
			caches.erase(c)
			create_tween().tween_property((c as Node3D).find_child("cache_lid", true, false), "rotation:x", LID_OPEN, 0.4).set_ease(Tween.EASE_OUT)
			mc.loot.earned += CACHE_CHIPS
			mc.hud.say(KEEPSAKES.get(mc.mission_id, []))
			PopText.spawn(get_tree().current_scene, p + Vector3(0, 2.4, 0), "HIDDEN CACHE  +%d CHIPS" % CACHE_CHIPS, Color(1.0, 0.85, 0.2))
			Sfx.play(get_tree().current_scene, "pickup")
			Save.write()
			break
	if pedestal != null and (Vector2(p.x - pedestal.global_position.x, p.z - pedestal.global_position.z).length() < 2.4 or p.z < pedestal.global_position.z - 5.0):
		take_gauntlets()   # walking past also counts: Mission 4 must not start without them
	for g in gates:
		g.locked = mc.state == &"arena"
	_move_walls(delta)
	_check_ambush(p)
	_ride(delta, p)

# ---------- walls that move with Debt ----------
func _move_walls(delta: float) -> void:
	if shift.is_empty():
		return
	var every := float(mc.level.get_meta("shift_every", 0.0))
	if every > 0.0:                     # the archive: bookcases on rails, by the clock
		_shift_t += delta * TimeDebt.world_scale
		if _shift_t >= every:
			_shift_t = 0.0
			shifted = not shifted
			_grind()
	elif not shifted and TimeDebt.debt >= SHIFT_AT:
		shifted = true
		mc.story.say("shift")
		_grind()
		Events.camera_shake_requested.emit(0.12, 0.5)
	elif every <= 0.0 and shifted and TimeDebt.debt <= SHIFT_BACK_AT:
		shifted = false
		_grind()
	for s in shift:
		var n := s[0] as Node3D
		var next := n.global_position.move_toward(s[2] if shifted else s[1], SHIFT_SPEED * delta)
		if next != n.global_position and not _in_the_way(n, next):
			n.global_position = next

## The player stands where the wall wants to go: wait, never crush. A wall that slides along or away from him keeps moving,
## or leaning on it would hold it shut for ever.
func _in_the_way(n: Node3D, next: Vector3) -> bool:
	var d := mc.player.global_position - next
	if d.y <= -1.0 or d.y >= 3.0:
		return false
	var gap := _gap(d)
	return gap < 0.45 and gap < _gap(mc.player.global_position - n.global_position) - 0.0001

func _gap(d: Vector3) -> float:
	return Vector2(maxf(absf(d.x) - 3.0, 0.0), maxf(absf(d.z) - 0.3, 0.0)).length()

# ---------- alley ambushes ----------
func _check_ambush(p: Vector3) -> void:
	var list: Array = mc.spawner.waves.ambushes
	for i in list.size():
		if ambushed.has(i) or -p.z < float(list[i][0]) or mc.state != &"between":
			continue
		ambushed[i] = true
		for e in list[i][1]:
			var at := Vector3(e[1], 0, -float(e[2]))
			at.y = mc.floor_y(Vector3(at.x, p.y + 1.5, at.z))
			mc.story.extras.append(mc.spawner.spawn_enemy(e[0], at, false))

## Heavy things slide: heard from the nearest one.
func _grind() -> void:
	var best := Vector3.INF
	for s in shift:
		var at: Vector3 = (s[0] as Node3D).global_position
		if best == Vector3.INF or at.distance_squared_to(mc.player.global_position) < best.distance_squared_to(mc.player.global_position):
			best = at
	Sfx.play(get_tree().current_scene, "gate_up", best, -4.0)

# ---------- the tower lift (Mission 5) ----------
## Indoors now: no rain in front of the camera.
func dry() -> void:
	for r in ["Rain0", "Rain1"]:
		var rain := mc.rig.get_node_or_null("Arm/Camera/" + r) as Node3D
		if rain != null:
			rain.visible = false

func _ride(delta: float, p: Vector3) -> void:
	if lift_state == 2 or not mc.level.has_node("lift_centre"):
		return
	var c := (mc.level.get_node("lift_centre") as Node3D).global_position
	if lift_state == 0:
		if Vector2(p.x - c.x, p.z - c.z).length() < 2.2:
			lift_state = 1
			dry()
			mc.set_gate(1, false)
			mc.story.say("lift")
			mc.story.objective("lift")
			for i in 6:   # lit storeys that slide past the open shaft
				var b := _box(mc.level, Vector3(7.8, 0.12, 0.06), Vector3.ZERO, Color(1.0, 0.75, 0.3), 2.0)
				b.global_position = c + Vector3(0, i * 2.0, -3.9)
				_bands.append(b)
		return
	_lift_t += delta
	Events.camera_shake_requested.emit(0.012, 0.1)
	for b in _bands:
		b.global_position.y = c.y + fposmod(b.global_position.y - c.y - 5.0 * delta, 12.0)
	if _lift_t >= LIFT_S:
		lift_state = 2
		for b in _bands:
			b.queue_free()
		_bands.clear()
		var to := (mc.level.get_node("respawn_01") as Node3D).global_position + Vector3(0, 0.05, 0)
		mc.player.velocity = Vector3.ZERO
		mc.player.global_position = to
		mc.player.spawn_transform = Transform3D(Basis.IDENTITY, to)
		mc.player.snap_face(Vector3(0, 0, -1))
		mc.rig.yaw = 0.0
		mc.rig.global_position = to + Vector3(0, mc.rig.pivot_height, 0)
