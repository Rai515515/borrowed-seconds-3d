class_name ActBoss
extends Collector
## Bosses of the new acts. Same body as the Collector (stagger bar, roar, three phases, stolen Seconds); what they do is a
## list per phase in KITS. Every attack is marked on the floor first. Sweep and quake are jumped, waves are side-stepped.
const KITS := {
	"harbourmaster": {1: ["sweep", "slam", "charge"], 2: ["sweep", "slam", "charge", "shots", "wave"], 3: ["sweep", "charge", "wave", "quake", "quake", "shots"]},
	"foreman": {1: ["slam", "shots", "sweep"], 2: ["slam", "quake", "shots", "charge"], 3: ["quake", "wave", "slam", "charge", "sweep"]},
	"echo": {1: ["combo", "charge", "shots"], 2: ["combo", "charge", "blink", "blink", "shots"], 3: ["combo", "blink", "charge", "midnight", "wave"]},
}
const CLOSE: Array[String] = ["slam", "combo", "sweep"]      # not worth trying from far away
const SWEEP_R := 5.5
const SLAM_AHEAD := 2.0
const SLAM_R := 3.1
const WAVE_LANES := [-4.4, 0.0, 4.4]
const WAVE_W := 2.6
const WAVE_L := 20.0
const QUAKE_BANDS := [[0.0, 4.5], [4.5, 9.0], [9.0, 14.0]]
const QUAKE_STEP := 0.55
const JUMP_CLEAR := 0.5
const COMBO_R := 3.0
var band: int = 0
var swings: int = 0
var _aim: Vector3 = Vector3.FORWARD

func _ready() -> void:
	super()
	for n in ["sweep", "slam", "charge", "shots", "wave", "quake", "combo"]:
		_moves[n] = load("res://data/enemies/boss_%s.tres" % n)
	var lamp := OmniLight3D.new()
	lamp.light_color = data.telegraph_color.lerp(Color.WHITE, 0.5)
	lamp.light_energy = 1.8
	lamp.omni_range = 5.0
	pivot.add_child(lamp)
	lamp.position = Vector3(0, 2.0, -1.5)

func _choose_attack(dist: float) -> void:
	var pool: Array = (KITS[String(data.id)][phase] as Array).duplicate()
	if dist > 4.6:
		pool = pool.filter(func(n: String) -> bool: return not CLOSE.has(n))
	if pool.is_empty():
		pool = ["charge"]
	var pick: String = pool[randi() % pool.size()]
	if pick == _last_attack:
		pick = pool[randi() % pool.size()]
	start_attack_named(forced_attack if forced_attack != "" else pick)

func _mine() -> bool:
	return attack_name in ["sweep", "slam", "charge", "shots", "wave", "quake", "combo"]

func _begin_windup(root: Node) -> void:
	if not _mine():
		super(root)
		return
	var c := data.telegraph_color
	var s := move.startup_s
	Sfx.play(root, "tele_heavy", global_position)
	face(flat_to_player(), 9999.0)
	_aim = facing()
	match attack_name:
		"sweep":
			visual.play(&"U2_Sword_Regular_B", clampf(0.27 / s, 0.2, 2.0), 0.1)
			FloorMark.circle(root, global_position, SWEEP_R, c, s)
		"slam":
			visual.play(&"U2_OverhandThrow", clampf(0.4 / s, 0.2, 2.0), 0.1)
			FloorMark.circle(root, global_position + _aim * SLAM_AHEAD, SLAM_R, c, s)
		"charge":
			visual.play(&"U2_Sword_Dash_RM", clampf(0.33 / s, 0.2, 2.0), 0.1)
			FloorMark.line(root, global_position, _aim, move.lunge_speed * move.active_s + 1.8, 1.8, c, s)
		"shots":
			visual.play(&"Spell_Simple_Shoot", clampf(0.25 / s, 0.2, 2.0), 0.1)
			for i in move.shots:
				FloorMark.line(root, global_position, _aim.rotated(Vector3.UP, (i - (move.shots - 1) * 0.5) * move.shot_spread), 16.0, 0.45, c, s)
		"wave":
			visual.play(&"U2_OverhandThrow", clampf(0.4 / s, 0.2, 2.0), 0.1)
			var side := _aim.cross(Vector3.UP)
			for x in WAVE_LANES:
				FloorMark.line(root, global_position + side * x, _aim, WAVE_L, WAVE_W, c, s)
		"quake":
			visual.hold_pose(&"U2_OverhandThrow", 0.25)
			for i in QUAKE_BANDS.size():
				FloorMark.sector(root, global_position, QUAKE_BANDS[i][0], QUAKE_BANDS[i][1] - 0.15, 0.0, TAU, c, s + i * QUAKE_STEP)
		"combo":
			swings = 0
			visual.play(&"U2_Sword_Regular_A", clampf(0.27 / s, 0.2, 2.0), 0.1)
			FloorMark.sector(root, global_position, 0.0, COMBO_R, pivot.rotation.y - 1.1, 2.2, c, s)

func _hit(info: HitInfo) -> void:
	var p := get_player()
	if p != null and p.receive_hit(info):
		on_player_hit()

func _begin_strike(root: Node) -> void:
	if not _mine():
		super(root)
		return
	visual.set_telegraph(0.6)
	var p := get_player()
	if p == null:
		return
	var d := flat_to_player()
	var up := p.global_position.y - global_position.y
	if not attack_name in ["quake", "combo"]:
		Sfx.play(root, "shot" if attack_name == "shots" else ("slam" if attack_name in ["slam", "wave"] else "swing_heavy"), global_position)
	match attack_name:
		"sweep":
			Events.camera_shake_requested.emit(0.1, 0.2)
			for i in 10:
				var a := TAU * i / 10.0
				HitSpark.spawn(root, global_position + Vector3(sin(a), 0, cos(a)) * (SWEEP_R - 0.8) + Vector3(0, 0.5, 0), data.telegraph_color, 1.2)
			if d.length() <= SWEEP_R + 0.2 and up < JUMP_CLEAR:
				_hit(make_info(move, d))
		"slam":
			var at := global_position + _aim * SLAM_AHEAD
			Events.camera_shake_requested.emit(0.2, 0.3)
			HitSpark.spawn(root, at + Vector3(0, 0.3, 0), data.telegraph_color, 2.5)
			if area_hit(move, at, SLAM_R):
				on_player_hit()
		"charge":
			hitbox.begin_swing(make_info(move))
			hitbox.set_active(true)
		"shots":
			for i in move.shots:
				var dir := _aim.rotated(Vector3.UP, (i - (move.shots - 1) * 0.5) * move.shot_spread)
				var o := Orb.spawn(root, global_position + Vector3(0, 1.1, 0) + dir * 0.9, dir, move, self)
				o.speed = move.shot_speed
				o.homing = 0.0
				o.set_model(move.shot_model)
		"wave":
			Events.camera_shake_requested.emit(0.15, 0.25)
			var side := _aim.cross(Vector3.UP)
			var along := d.dot(_aim)
			var across := d.dot(side)
			for x in WAVE_LANES:
				for k in 4:
					HitSpark.spawn(root, global_position + side * x + _aim * (2.0 + k * 4.5) + Vector3(0, 0.4, 0), data.telegraph_color, 1.8)
				if along > -0.5 and along < WAVE_L and absf(across - x) < WAVE_W * 0.5 + 0.25 and up < 1.4:
					_hit(make_info(move, _aim))
		"quake":
			band = 0
		"combo":
			_swing()

func _swing() -> void:
	swings += 1
	Sfx.play(get_tree().current_scene, "swing_heavy", global_position)
	var d := flat_to_player()
	HitSpark.spawn(get_tree().current_scene, global_position + facing() * 1.8 + Vector3(0, 1.0, 0), data.telegraph_color, 1.6)
	if d.length() <= COMBO_R + 0.2 and facing().dot(d.normalized()) > 0.3 and get_player().global_position.y - global_position.y < 1.6:
		_hit(make_info(move, d))

func boss_update(s: StringName, t: float, d: float) -> void:
	if s == &"strike" and _mine():
		match attack_name:
			"charge":
				if t < move.active_s:
					velocity.x = _aim.x * move.lunge_speed
					velocity.z = _aim.z * move.lunge_speed
					return
			"quake":
				friction(40.0)
				while band < QUAKE_BANDS.size() and t >= band * QUAKE_STEP:
					var r: Array = QUAKE_BANDS[band]
					band += 1
					Sfx.play(get_tree().current_scene, "slam", global_position)
					Events.camera_shake_requested.emit(0.14, 0.2)
					for i in 9:
						var a := TAU * i / 9.0
						HitSpark.spawn(get_tree().current_scene, global_position + Vector3(sin(a), 0, cos(a)) * (r[0] + r[1]) * 0.5 + Vector3(0, 0.3, 0), data.telegraph_color, 1.4)
					var p := get_player()
					var flat := flat_to_player()
					if p != null and flat.length() >= r[0] and flat.length() < r[1] and p.global_position.y - global_position.y < JUMP_CLEAR:
						_hit(make_info(move, flat))
				if band >= QUAKE_BANDS.size() and t >= QUAKE_BANDS.size() * QUAKE_STEP:
					change_state(&"recover")
				return
			"combo":
				if swings < 3:
					face(flat_to_player(), 7.0)
					var f := facing()
					velocity.x = f.x * 3.5
					velocity.z = f.z * 3.5
					var due := swings * 0.42
					if t >= due - 0.3 and t - d < due - 0.3:
						visual.play([&"U2_Sword_Regular_A", &"U2_Sword_Regular_B", &"U2_Sword_Regular_C"][swings], 1.0, 0.05)
						FloorMark.sector(get_tree().current_scene, global_position, 0.0, COMBO_R, pivot.rotation.y - 1.1, 2.2, data.telegraph_color, 0.3)
					if t >= due:
						_swing()
				elif t >= 1.1:
					change_state(&"recover")
				return
	super(s, t, d)
