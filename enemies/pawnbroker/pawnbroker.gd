class_name Regent
extends Collector
## THE REGENT, final boss (files keep the old working title "pawnbroker"). His face is hidden until the first phase ends
## (drop_mask). In phase 3 two command links feed him from the regulator: while one stands he hardly takes damage.
## When he is beaten he goes down on one knee: he is not killed. Same three-phase body as the Collector (stagger, roar, stolen Seconds) with his own attacks:
##  sweep  - chain at hip height, 6 m round him: jump it (or stand further out)
##  coins  - three quick flicks, each a fan of three: dodge through or slash back
##  slam   - stamp-hammer in front of him
##  freeze - from phase 2: circles of stopped time stay on the floor; borrowing inside one burns Seconds twice as fast
##  midnight - phase 3: the tower clock calls in the floor, four slices of twelve (stands in for moving floor pieces)
## Phase 3 chains a second attack onto the first.
const SWEEP_REACH := 6.0
const SWEEP_JUMP := 0.55       # feet higher than this clear the chain
const SLAM_AHEAD := 1.9
const SLAM_RADIUS := 3.0
const FREEZE_RADIUS := 2.8
const FREEZE_S := 10.0
const FLICKS := 3
const MINE: Array[String] = ["sweep", "coins", "slam", "freeze"]
const SHIELD := 0.35             # what gets through while a command link stands
var masked: bool = true
const JAM_S := 16.0             # Mara, then Orin, jams a link if you leave it alone this long
signal link_jammed(first: bool)
var _jam_t: float = 0.0
var links: Array[MissionTarget] = []
var freezes: Array = []        # [centre, seconds left]
var _flick: int = 0
var _chained: bool = false
var _chain_mesh: Node3D
var _hammer: BoneAttachment3D

func _ready() -> void:
	super()
	stagger_mult = 1.35
	visual.wear("regent")
	for n in MINE:
		_moves[n] = load("res://data/enemies/pawnbroker_%s.tres" % n)
	var lamp := OmniLight3D.new()   # oxblood on a dark floor: he carries his own light
	lamp.light_color = Color(1.0, 0.85, 0.6)
	lamp.light_energy = 2.2
	lamp.omni_range = 5.5
	lamp.shadow_enabled = false
	pivot.add_child(lamp)
	lamp.position = Vector3(0, 2.0, -1.6)
	_chain_mesh = (load("res://assets/models/pawnbroker/bs3d_weapon_pawn_chain.glb") as PackedScene).instantiate() as Node3D
	_chain_mesh.visible = false
	add_child(_chain_mesh)
	_hammer = BoneAttachment3D.new()
	visual.skeleton.add_child(_hammer)
	_hammer.bone_name = "DEF-hand.R"
	var h := (load("res://assets/models/pawnbroker/bs3d_weapon_pawn_hammer.glb") as PackedScene).instantiate() as Node3D
	h.position = visual.weapon_pos
	h.rotation_degrees = visual.weapon_rot_deg
	_hammer.add_child(h)
	_hammer.visible = false

## The mask and the cowl come off and fall to the floor. `at_once` = he starts without them (a retry after the reveal).
func drop_mask(at_once: bool = false) -> void:
	if not masked:
		return
	masked = false
	var ba := visual.skeleton.get_node_or_null("Gear_DEF-head") as Node3D
	if ba == null:
		return
	for mi in ba.get_children():
		visual._meshes.erase(mi)
		# It is his no longer: left on, the flash overlay tints the mask on the floor whenever he flashes, and as the
		# last holder of that material it raises "material is null" when it is freed (tests/sim/sim_mask_release).
		(mi as GeometryInstance3D).material_overlay = null
		if at_once or not is_inside_tree():
			mi.queue_free()
			continue
		var from := (mi as Node3D).global_transform
		ba.remove_child(mi)
		get_tree().current_scene.add_child(mi)
		(mi as Node3D).global_transform = from
		var to := from.origin + facing() * 1.1
		to.y = global_position.y + 0.12
		var tw := (mi as Node3D).create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_interval(0.25)
		tw.tween_property(mi, "global_position", to, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(mi, "rotation", (mi as Node3D).rotation + Vector3(1.5, 0.5, 0.3), 0.65)
		tw.tween_interval(20.0)
		tw.tween_callback(mi.queue_free)
	if not at_once and is_inside_tree():
		Ambience.sound("mask_off")
		for i in 3:
			HitSpark.spawn(get_tree().current_scene, global_position + Vector3(0, 2.7, 0), Color(1.0, 0.85, 0.4), 1.6)

func linked() -> bool:
	return links.any(func(l: Variant) -> bool: return is_instance_valid(l) and l.is_alive())

func receive_hit(info: HitInfo) -> bool:
	if linked():
		var full := info.damage
		info.damage = full * SHIELD
		var got := super(info)
		info.damage = full
		return got
	return super(info)

## Beaten, not dead: down on one knee until the story is done with him.
func _die(_info: HitInfo) -> void:
	_dead = true
	_reset_attack()
	remove_from_group("targetable")
	remove_from_group("clockers")
	died.emit(self)
	Events.enemy_died.emit(self)
	set_physics_process(false)
	hurtbox.set_deferred("monitorable", false)
	visual.set_telegraph(0.0)
	visual.set_glow(Color(0, 0, 0, 0))
	visual.play(&"B3_Boss_Stagger", 1.0, 0.2)
	visual.anim.animation_finished.connect(func(_n: StringName) -> void: visual.play(&"Crouch_Idle", 1.0, 0.4), CONNECT_ONE_SHOT)

func _choose_attack(dist: float) -> void:
	var pool: Array[String] = ["coins", "coins", "sweep"]
	if dist <= 4.0:
		pool = ["slam", "slam", "sweep"]
	if phase >= 2 and freezes.is_empty():
		pool.append_array(["freeze", "freeze"])
	if phase >= 3:
		pool.append_array(["midnight", "midnight"])
	var pick: String = pool[randi() % pool.size()]
	if pick == _last_attack:
		pick = pool[randi() % pool.size()]
	_chained = false
	start_attack_named(forced_attack if forced_attack != "" else pick)

func boss_enter(s: StringName) -> void:
	super(s)
	if _hammer != null and s != &"windup" and s != &"strike" and s != &"recover":
		_hammer.visible = false
	if s == &"circle":
		gap *= 0.75         # less waiting than the Collector
	elif s == &"stagger":
		visual.play(&"B3_Boss_Stagger", 1.0, 0.15)

func _reset_attack() -> void:
	super()
	_chain_mesh.visible = false
	_hammer.visible = false

func _begin_windup(root: Node) -> void:
	_hammer.visible = false
	if not MINE.has(attack_name):
		super(root)
		return
	Sfx.play(root, "tele_heavy", global_position)
	var c := data.telegraph_color
	match attack_name:
		"sweep":
			visual.play_move(&"B3_Chain_Sweep", 1.0, move.startup_s, 1.0, &"Idle")
			FloorMark.circle(root, global_position, SWEEP_REACH, c, move.startup_s)
		"coins":
			visual.play_move(&"B3_Coin_Throw", 0.63, move.startup_s, 0.9, &"Idle")
			for a in [0.0, 0.3, -0.3]:
				FloorMark.line(root, global_position, facing().rotated(Vector3.UP, a), 12.0, 0.4, c, move.startup_s)
		"slam":
			_hammer.visible = true
			visual.play_move(&"B3_Hammer_Slam", 1.1, move.startup_s, 1.0, &"Idle")
			FloorMark.circle(root, global_position + facing() * SLAM_AHEAD, SLAM_RADIUS, c, move.startup_s)
		"freeze":
			visual.play_move(&"B3_Boss_Summon", 0.8, move.startup_s, 0.85, &"Idle")

func _begin_strike(root: Node) -> void:
	if not MINE.has(attack_name):
		super(root)
		return
	visual.set_telegraph(0.6)
	var p := get_player()
	var d := flat_to_player()
	if attack_name != "coins":
		Sfx.play(root, {"sweep": "swing_heavy", "slam": "slam", "freeze": "blink"}[attack_name], global_position)
	match attack_name:
		"sweep":
			_chain_mesh.visible = true
			Events.camera_shake_requested.emit(0.1, 0.2)
			if d.length() <= SWEEP_REACH + 0.3 and p.global_position.y - global_position.y < SWEEP_JUMP:
				if p.receive_hit(make_info(move, d)):
					on_player_hit()
		"coins":
			_flick = 0
		"slam":
			var at := global_position + facing() * SLAM_AHEAD
			Events.camera_shake_requested.emit(0.22, 0.3)
			HitSpark.spawn(root, at + Vector3(0, 0.3, 0), data.telegraph_color, 2.5)
			if area_hit(move, at, SLAM_RADIUS):
				on_player_hit()
		"freeze":
			for i in 3:
				var a := randf() * TAU
				var spot := centre + Vector3(cos(a), 0, sin(a)) * randf_range(3.0, 8.0) if i > 0 else Vector3(p.global_position.x, centre.y, p.global_position.z)
				freezes.append([spot, FREEZE_S])
				var f := FloorMark.circle(root, spot + Vector3(0, 0.02, 0), FREEZE_RADIUS, Color(0.3, 0.8, 1.0), FREEZE_S)
				f.peak = 0.35

func boss_update(s: StringName, t: float, d: float) -> void:
	if s == &"windup" and MINE.has(attack_name) and t < move.startup_s - 0.25:
		face(flat_to_player(), 8.0)
	if s == &"strike" and attack_name == "coins":
		while _flick < FLICKS and t >= _flick * 0.2:
			_flick += 1
			Sfx.play(get_tree().current_scene, "pickup", global_position, 4.0)
			face(flat_to_player(), 60.0)
			var from := global_position + Vector3(0, 1.1, 0) + facing() * 0.9
			for a in [0.0, 0.3, -0.3]:
				var o := Orb.spawn(get_tree().current_scene, from, facing().rotated(Vector3.UP, a), move, self)
				o.speed = 12.0
				o.homing = 0.0
				o.set_model("coin")
	if s == &"strike" and attack_name == "sweep":
		var ang := lerpf(-1.7, 1.7, clampf(t / move.active_s, 0.0, 1.0)) + pivot.rotation.y
		_chain_mesh.global_position = global_position + Vector3(0, 0.5, 0)
		_chain_mesh.global_rotation = Vector3(0, ang + PI, 0)      # laid along its own +Z
	elif _chain_mesh.visible:
		_chain_mesh.visible = false
	if s == &"recover" and phase == 3 and not _chained and MINE.has(attack_name) and t >= 0.3 and forced_attack == "":
		_chained = true
		if randf() < 0.6:
			start_attack_named("slam" if flat_to_player().length() < 4.0 else "coins")
			return
	super(s, t, d)

func _physics_process(delta: float) -> void:
	if linked():
		_jam_t += delta * time_scale_here()
		if _jam_t >= JAM_S:
			_jam_t = 0.0
			for l in links:
				if is_instance_valid(l) and l.is_alive():
					link_jammed.emit(links.all(func(x: Variant) -> bool: return is_instance_valid(x) and x.is_alive()))
					l._break()
					break
	var inside := false
	var p := get_player()
	for i in range(freezes.size() - 1, -1, -1):
		freezes[i][1] -= delta * TimeDebt.world_scale
		if freezes[i][1] <= 0.0:
			freezes.remove_at(i)
		elif p != null and Vector2(p.global_position.x - freezes[i][0].x, p.global_position.z - freezes[i][0].z).length() <= FREEZE_RADIUS:
			inside = true
	TimeDebt.drain_mult = 2.0 if inside and is_alive() else 1.0
	super(delta)

func _exit_tree() -> void:
	TimeDebt.drain_mult = 1.0
