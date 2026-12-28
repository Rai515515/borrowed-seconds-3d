extends RefCounted
## A film-local director. Everything follows the current beat's normalized time:
## a tap advances to a complete, deterministic pose rather than racing a tween.
var film: String
var stage: Node3D
var actors: Dictionary = {}
var home: Dictionary = {}
var props: Dictionary = {}
var ink: Array[MeshInstance3D] = []
var rain: MultiMeshInstance3D
var rain_home: Array[Vector3] = []
var visitor: Node3D
var patient: Node3D
var pen: Node3D
var signing: Node3D
var girl: Node3D
var reach: SkeletonModifier3D

func _init(id: String, root: Node3D) -> void:
	film = id
	stage = root
	if stage == null:
		return
	for n in stage.find_children("*", "Node3D", true, false):
		if n.has_meta("film_role"):
			var role: String = n.get_meta("film_role")
			actors[role] = n
			home[role] = (n as Node3D).position
	if film == "ending_table":
		for role in stage.get("actors"):
			actors[role] = stage.get("actors")[role]
	match film:
		"memory_m1":
			_room(Color(0.19, 0.23, 0.25), Color(0.36, 0.43, 0.49))
			visitor = stage.find_child("hand_visitor", true, false) as Node3D
			patient = stage.find_child("hand_patient", true, false) as Node3D
			if visitor != null: home["visitor"] = visitor.position
			if patient != null: home["patient"] = patient.position
			props["dial"] = _dial(Vector3(0.44, 0.94, 0.16))
			props["dial"].visible = false
		"memory_m2":
			girl = stage.get_child(0) as Node3D
			_add_reach(girl)
			for j in 6:
				var h := 3.2 + float(j % 3) * 1.2
				_box(Vector3(3.0,h,2.0),Vector3(-7.5+j*3.0,h/2.0-1.0,-20.0-float(j%2)*4.0),Color(0.33,0.39,0.43))
			var dex := HubNpc.spawn("young_dexter")
			stage.add_child(dex)
			dex.position = Vector3(0.7, 0.0, 0.35)
			dex.rotation.y = deg_to_rad(158)
			dex.scale = Vector3.ONE * 0.72
			actors["young_dexter"] = dex
			props["orange"] = _orange(Vector3(0.2, 1.44, -1.7))
			props["orange"].visible = false
		"memory_m3":
			_room(Color(0.16, 0.20, 0.28), Color(0.24, 0.40, 0.46))
			pen = stage.find_child("pen", true, false) as Node3D
			signing = stage.find_child("hand_signing", true, false) as Node3D
			if pen != null: home["pen"] = pen.position
			if signing != null: home["signing"] = signing.position
			_box(Vector3(0.32, 0.004, 0.25), Vector3(0.47, 0.812, -0.13), Color(0.12, 0.28, 0.33))
			for k in 5:
				_box(Vector3(0.24, 0.002, 0.004), Vector3(0.47, 0.816, -0.225 + k * 0.035), Color(0.32, 0.59, 0.65))
			for k in 6:
				var line := _box(Vector3(0.025, 0.002, 0.004), Vector3(-0.058 + k * 0.018, 0.806, 0.126 + sin(k * 1.8) * 0.014), Color(0.08, 0.07, 0.06))
				line.rotation.y = sin(k * 0.9) * 0.7
				line.visible = false
				ink.append(line)
		"memory_workshop":
			_add_reach(_actor("young_mara"))
			props["cloth"] = _box(Vector3(0.23, 0.03, 0.18), Vector3(0, 1.2, -2.2), Color(0.56, 0.48, 0.36))
			props["cloth"].visible = false
		"memory_plan":
			for k in 5:
				props["spark%d" % k] = _ball(0.065, Vector3(200, 1.18, -3.0), Color(0.35, 0.75, 0.9), 0.65)
				props["spark%d" % k].visible = false
		"prologue", "ending_city", "ending_extra":
			props["transfer"] = _ball(0.068, Vector3.ZERO, Color(0.34, 0.76, 0.84), 0.65)
			props["transfer"].visible = false
			if film == "ending_extra":
				props["orange"] = _orange(Vector3(6.4, 1.1, -0.5))
				props["orange"].visible = false
			elif film == "prologue":
				_rain_setup()
		"ending_table":
			props["bowl"] = _bowl(Vector3(2.6, 1.05, -0.08))
			props["bowl"].visible = false

func _add_reach(n: Node3D) -> void:
	if n == null: return
	var sk := n.find_child("Skeleton3D",true,false) as Skeleton3D
	if sk == null: return
	reach = preload("res://ui/memory/film_reach.gd").new()
	reach.influence = 0.0
	sk.add_child(reach)

func _reach_at(at: Vector3, k: float, on: bool) -> void:
	if reach == null: return
	reach.set("target",stage.to_global(at))
	reach.influence = clampf(sin(k*PI)*0.90,0.0,1.0) if on else 0.0

func _material(col: Color, glow: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.86
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m

func _mesh(mesh: PrimitiveMesh, at: Vector3, col: Color, glow: float = 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = _material(col, glow)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(n)
	n.position = at
	return n

func _box(size: Vector3, at: Vector3, col: Color) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return _mesh(m, at, col)

func _ball(radius: float, at: Vector3, col: Color, glow: float = 0.0) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 12
	m.rings = 6
	return _mesh(m, at, col, glow)

func _disc(radius: float, height: float, at: Vector3, col: Color) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius * 0.86
	m.height = height
	m.radial_segments = 24
	return _mesh(m, at, col)

func _dial(at: Vector3) -> MeshInstance3D:
	var base := _disc(0.075, 0.032, at, Color(0.33, 0.26, 0.14))
	var face := _disc(0.06, 0.005, at + Vector3(0,0.019,0), Color(0.84, 0.75, 0.49))
	face.reparent(base)
	for k in 12:
		var a := TAU * k / 12.0
		var mark := _box(Vector3(0.003,0.002,0.009), at + Vector3(sin(a)*0.049,0.023,cos(a)*0.049), Color(0.13,0.12,0.09))
		mark.rotation.y = a
		mark.reparent(base)
	var h := _box(Vector3(0.004,0.003,0.037), at + Vector3(0,0.023,-0.014), Color(0.13,0.12,0.09))
	h.reparent(base)
	return base

func _orange(at: Vector3) -> MeshInstance3D:
	var fruit := _ball(0.076, at, Color(0.9, 0.39, 0.09))
	fruit.scale.y = 0.56
	return fruit

func _bowl(at: Vector3) -> MeshInstance3D:
	var outer := _disc(0.14, 0.10, at, Color(0.42, 0.20, 0.14))
	var soup := _disc(0.12, 0.014, at + Vector3(0, 0.051, 0), Color(0.72, 0.50, 0.24))
	soup.reparent(outer)
	return outer

func _room(wall: Color, window: Color) -> void:
	_box(Vector3(4.8,0.07,4.8), Vector3(0,-0.045,0), Color(0.22,0.23,0.24))
	_box(Vector3(4.8,2.9,0.12), Vector3(0,1.40,-1.7), wall)
	_box(Vector3(1.52,1.15,0.055), Vector3(-0.4,1.56,-1.61), window)
	for x in [-1.17,-0.4,0.37]:
		_box(Vector3(0.05,1.23,0.08), Vector3(x,1.56,-1.55), Color(0.42,0.40,0.35))
	for y in [0.98,1.56,2.14]:
		_box(Vector3(1.57,0.045,0.08), Vector3(-0.4,y,-1.55), Color(0.42,0.40,0.35))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.78,0.89,0.97)
	lamp.light_energy = 0.85
	lamp.omni_range = 5.5
	stage.add_child(lamp)
	lamp.position = Vector3(-0.40,1.7,-1.3)

func _rain_setup() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var streak := BoxMesh.new()
	streak.size = Vector3(0.013, 0.21, 0.013)
	streak.material = _material(Color(0.24,0.36,0.45),0.14)
	mm.mesh = streak
	mm.instance_count = 38
	rain = MultiMeshInstance3D.new()
	rain.multimesh = mm
	stage.add_child(rain)
	var rng := RandomNumberGenerator.new()
	rng.seed = 143
	for k in mm.instance_count:
		rain_home.append(Vector3(rng.randf_range(6.0,15.0), rng.randf_range(0.5,5.5), rng.randf_range(12.0,19.5)))
	rain.visible = false

func _actor(role: String) -> Node3D:
	return actors.get(role) as Node3D

func _pose(role: String, clip: StringName, repeat: StringName = &"Idle") -> void:
	var n := _actor(role)
	if not is_instance_valid(n):
		return
	if n is PlayerVisual:
		var pv := n as PlayerVisual
		if pv.has_clip(clip):
			if clip == &"Interact" or clip == &"PickUp_Table": pv.play_then(clip,0.9,repeat)
			else: pv.play(clip,1.0,0.24)
	elif n is HubNpc:
		var h := n as HubNpc
		if h.anim != null and h.anim.has_animation(clip):
			h.play_clip(clip)
			if clip == &"Interact" or clip == &"PickUp_Table":
				h.anim.seek(0.0,true)

func _point(role: String, side: String = "L", up: float = 1.1) -> Vector3:
	var n := _actor(role)
	if not is_instance_valid(n): return Vector3.ZERO
	var sk := n.find_child("Skeleton3D",true,false) as Skeleton3D
	if sk != null:
		var b := sk.find_bone("DEF-hand." + side)
		if b >= 0:
			return stage.to_local(sk.global_transform * sk.get_bone_global_pose(b).origin)
	return stage.to_local(n.global_position + Vector3(0,up,0))

func _arc(a: Vector3, b: Vector3, k: float, rise: float) -> Vector3:
	return a.lerp(b,k) + Vector3.UP * sin(k*PI) * rise

func _transfer(a: String, b: String, k: float) -> void:
	var orb := props.get("transfer") as Node3D
	if orb == null or _actor(a) == null or _actor(b) == null: return
	orb.visible = true
	var from := _point(a,"L")
	var to := _point(b,"L")
	orb.position = _arc(from,to,smoothstep(0.12,0.82,k),0.14)
	orb.scale = Vector3.ONE * (0.45 + 0.75 * sin(clampf(k,0.0,1.0)*PI))

func beat(i: int, speaker: String) -> void:
	if stage == null: return
	if props.has("transfer"):
		props["transfer"].visible = false
	match film:
		"prologue":
			if i == 1:
				_pose("opening_giver",&"Interact")
				_pose("opening_receiver",&"Idle_Talking")
			elif i == 3: _pose("roof_runner",&"Sprint")
			elif i == 4: _pose("console_dexter",&"Interact")
		"memory_m2":
			if i == 1: _pose("young_dexter",&"Interact")
			elif i == 3: _pose("young_dexter",&"Idle_Talking")
		"memory_workshop":
			_pose("young_dexter",&"Sitting_Talking" if speaker == "YOUNG DEXTER" else &"Sitting_Idle")
			_pose("young_orin",&"Sitting_Talking" if speaker == "ORIN" else &"Sitting_Idle")
		"memory_plan":
			_pose("plan_dexter",&"Idle_Talking" if speaker == "DEXTER" else &"Idle")
			_pose("plan_mara",&"Idle_Talking" if speaker == "MARA" else &"Idle")
			if i == 11: _pose("console_dexter",&"Interact")
		"ending_city":
			if i in [1,2,3]:
				_pose("city_giver%d" % i,&"Interact")
				_pose("city_receiver%d" % i,&"Idle_Talking")
		"ending_extra":
			_pose("extra_frank",&"Idle_Talking" if speaker == "FRANK" else &"Idle")
			_pose("extra_nilo",&"Idle_Talking" if speaker == "NILO" else &"Idle")
			_pose("extra_mara",&"Idle_Talking" if speaker == "MARA" else &"Idle")
			_pose("extra_dexter",&"Idle_Talking" if speaker == "DEXTER" else &"Idle")
			if i == 4: _pose("extra_frank",&"Interact")
			if i == 8:
				_pose("extra_mara",&"Interact")
				_pose("extra_dexter",&"Interact")
		"ending_table":
			if i == 6: _pose("ITO",&"PickUp_Table")

func tick(i: int, k: float) -> void:
	if stage == null: return
	match film:
		"prologue":
			if i == 1: _transfer("opening_giver","opening_receiver",k)
			if i == 3 and _actor("roof_runner") != null:
				_actor("roof_runner").position = Vector3(400,0,lerpf(4.0,-34.0,k))
			if rain != null:
				rain.visible = i == 5
				if rain.visible:
					for j in rain_home.size():
						var pos := rain_home[j]
						pos.y = fposmod(pos.y - k * 17.0,5.5)
						rain.multimesh.set_instance_transform(j,Transform3D(Basis(Vector3.FORWARD,0.17),pos))
		"memory_m1":
			var q := smoothstep(0.12,0.85,k) if i == 2 else (1.0 if i > 2 else 0.0)
			if visitor != null:
				visitor.position = home["visitor"] + Vector3(0.10,0.035,0.02) * (1.0-q)
			if patient != null:
				patient.position = home["patient"] + Vector3(0,0.004*sin(k*TAU),0)
			props["dial"].visible = i >= 2
			props["dial"].position = Vector3(0.64,1.05,0.22).lerp(Vector3(0.35,0.86,0.10),q)
		"memory_m2":
			props["orange"].visible = i >= 1
			var end := _point("young_dexter","R")
			var start := Vector3(0.15,1.35,-1.48)
			if girl != null:
				var sk := girl.find_child("Skeleton3D",true,false) as Skeleton3D
				if sk != null:
					var bone := sk.find_bone("DEF-hand.R")
					if bone >= 0: start = stage.to_local(sk.global_transform * sk.get_bone_global_pose(bone).origin)
			var q := clampf((k - 0.14) / 0.62,0.0,1.0) if i == 1 else 1.0
			_reach_at(start.lerp(end,0.42)+Vector3.UP*0.25,k,i == 1)
			props["orange"].position = _arc(start,end,q,0.68)
			props["orange"].rotation.z = q*TAU
		"memory_m3":
			var q := smoothstep(0.12,0.85,k) if i == 6 else (1.0 if i > 6 else 0.0)
			var shift := Vector3(lerpf(0.0,-0.09,q),0.0015*sin(q*TAU*2.0),0.009*sin(q*TAU*3.0))
			if pen != null: pen.position = home["pen"] + shift
			if signing != null: signing.position = home["signing"] + shift
			for j in ink.size(): ink[j].visible = q >= float(j+1)/ink.size()
		"memory_workshop":
			props["cloth"].visible = i >= 4
			var q := clampf((k - 0.1)/0.64,0.0,1.0) if i == 4 else 1.0
			var start := _point("young_mara","R")
			var end := _point("young_orin","L")
			_reach_at(start.lerp(end,0.48) + Vector3.UP * 0.18,k,i == 4)
			props["cloth"].position = _arc(start,end,q,0.39)
			props["cloth"].rotation = Vector3(q*TAU,0.25,q*PI)
		"memory_plan":
			for j in 5:
				var n := props["spark%d" % j] as Node3D
				n.visible = i == 13
				var a := TAU*j/5.0
				n.position = Vector3(200,1.35,-2.65) + Vector3(cos(a)*k*2.7, k*(0.9+0.2*sin(a)), sin(a)*k*2.7)
				n.scale = Vector3.ONE * (1.0-k*0.72)
		"ending_city":
			if i in [1,2,3]: _transfer("city_giver%d" % i,"city_receiver%d" % i,k)
		"ending_extra":
			if i in [3,4]: _transfer("extra_frank","extra_nilo",k if i == 4 else 0.0)
			props["orange"].visible = i == 8
			if i == 8:
				var q := clampf((k-0.1)/0.62,0.0,1.0)
				props["orange"].position = _arc(_point("extra_mara","R"),_point("extra_dexter","L"),q,0.65)
				props["orange"].rotation.z = q*TAU
		"ending_table":
			props["bowl"].visible = i >= 6
			var q := smoothstep(0.1,0.85,k) if i == 6 else (1.0 if i > 6 else 0.0)
			props["bowl"].position = _arc(Vector3(2.6,1.04,-0.06),Vector3(0.46,0.96,0.23),q,0.11)
