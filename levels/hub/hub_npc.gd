class_name HubNpc
extends Node3D
## Night Market NPC figure (Draft 3). The pack glbs have no animation clips of their own, so each NPC gets an
## AnimationPlayer with the shared UAL library (same skeleton): Idle, or Walk for walkers (no more T-pose).
## The model faces +Z; face_point() turns it to look at a world point.
const LIBRARY_PATH := "res://assets/models/ual_library.res"
var model: Node3D
var anim: AnimationPlayer
var _clip: StringName = &""
var shape: MeshInstance3D
var bob_amp: float = 0.012
var bob_speed: float = 1.5
var phase: float = 0.0
var walking: bool = false       # walkers go back and forth between walk_a and walk_b at walk_speed
var walk_a: Vector3
var walk_b: Vector3
var walk_speed: float = 1.2
var walk_phase: float = 0.0
var stop_radius: float = 1.4    # stop while the player is this close
var _walk_dir: int = 1
var _t: float = 0.0
var _steps: Footsteps

static var _mesh_cache: Dictionary = {}

## Outfit names that Duet has made as real figures.
const REAL := {"wife": "ito_wife", "child": "ito_child", "clerk": "clerk", "shawl": "citizen_c", "cap": "citizen_a", "hood": "citizen_b"}

static func spawn(kind: String, gear: String = "") -> HubNpc:
	var n := HubNpc.new()
	n.name = "Npc_" + (gear if gear != "" else kind)
	if gear != "" and GearKit.own_model(gear, "npc") != null:   # Duet's own figure has arrived
		kind = gear
		gear = ""
	elif REAL.has(gear):
		kind = REAL[gear]
		gear = ""
	elif gear != "" and kind.begins_with("citizen_"):           # stand-in outfits fit the plain bodies, not the new citizens
		kind = "plain_a" if kind == "citizen_a" else "plain_b"
	var path := "res://assets/models/npc_%s/bs3d_npc_%s.glb" % [kind, kind]
	if kind in ["young_dexter", "young_orin"]:
		path = "res://assets/models/npc_ito_child/bs3d_%s.glb" % kind
	if kind == "courier":
		path = "res://assets/models/courier/bs3d_enemy_courier.glb"
	n.model = (load(path) as PackedScene).instantiate()
	n.add_child(n.model)
	var meshes := n.model.find_children("*", "MeshInstance3D", true, false)
	n.shape = (meshes[0] as MeshInstance3D) if not meshes.is_empty() else null
	if n.shape != null and n.shape.mesh != null:
		n.shape.mesh = _without_telegraph(n.shape.mesh)
	if gear != "":
		GearKit.dress(n.model.find_child("Skeleton3D", true, false) as Skeleton3D, gear)
	preload("res://player/visual/cast_finish.gd").attach(n.model)
	n._setup_anim()
	return n

static var _library: AnimationLibrary

func _setup_anim() -> void:
	if _library == null:
		_library = load(LIBRARY_PATH) as AnimationLibrary
	anim = AnimationPlayer.new()
	anim.name = "Anim"
	model.add_child(anim)
	anim.add_animation_library(&"", _library)
	bob_amp = 0.0   # the clip breathes; the old code bob would double it
	play_clip(&"Idle")

## Play a library clip (looping). Idle gets a random start + speed so a crowd does not move in step.
func play_clip(clip: StringName, speed: float = 1.0) -> void:
	if anim == null or not anim.has_animation(clip):
		return
	if clip == _clip:
		anim.speed_scale = speed
		return
	_clip = clip
	var a := _library.get_animation(clip)
	if a != null:
		a.loop_mode = Animation.LOOP_LINEAR
	anim.play(clip)
	anim.speed_scale = speed
	if a != null:
		anim.seek(fmod(absf(phase) * 0.37 + float(get_instance_id() % 97) / 97.0, 1.0) * a.length, true)

## Hub NPCs never attack, so drop the glb's enemy telegraph-glow surface (one draw call per NPC).
static func _without_telegraph(mesh: Mesh) -> Mesh:
	if _mesh_cache.has(mesh):
		return _mesh_cache[mesh]
	var keep: Array[int] = []
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i)
		if m != null and String(m.resource_name).to_lower().contains("telegraph"):
			continue
		keep.append(i)
	if keep.size() == mesh.get_surface_count():
		_mesh_cache[mesh] = mesh
		return mesh
	var out := ArrayMesh.new()
	for i in keep:
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(i))
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(i))
	_mesh_cache[mesh] = out
	return out

## Multiply the `_body` surface colour (e.g. darker clerk, crowd variety).
func tint_body(mult: Color) -> void:
	if shape == null or shape.mesh == null:
		return
	for i in shape.mesh.get_surface_count():
		var mat := shape.mesh.surface_get_material(i) as StandardMaterial3D
		if mat == null or not mat.resource_name.to_lower().contains("body"):
			continue
		var m := mat.duplicate() as StandardMaterial3D
		m.albedo_color = m.albedo_color * mult
		shape.set_surface_override_material(i, m)

func face_point(p: Vector3) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() < 0.05:
		return
	rotation.y = atan2(d.x, d.z)

## Walk a short loop between two points (1.2 m/s), pausing while the player stands close.
func set_walk_loop(a: Vector3, b: Vector3, start_phase: float = 0.0, speed: float = 1.2) -> void:
	walking = true
	play_clip(&"Walk", clampf(speed / 1.2, 0.6, 1.4))
	walk_a = a
	walk_b = b
	walk_phase = clampf(start_phase, 0.0, 1.0)
	walk_speed = speed
	_walk_dir = 1
	global_position = walk_a.lerp(walk_b, walk_phase)
	_face_dir(walk_b - walk_a)

func _face_dir(d: Vector3) -> void:
	if Vector2(d.x, d.z).length() > 0.001:
		rotation.y = atan2(d.x, d.z)

func _process(delta: float) -> void:
	_t += delta * bob_speed
	if walking:
		var pl := get_tree().get_first_node_in_group("player") as Node3D
		var stop := false
		if pl != null:
			var d := pl.global_position - global_position
			stop = Vector2(d.x, d.z).length() < stop_radius
		play_clip(&"Idle" if stop else &"Walk", 1.0 if stop else clampf(walk_speed / 1.2, 0.6, 1.4))
		if not stop:
			var seg := walk_a.distance_to(walk_b)
			if seg > 0.01:
				walk_phase += float(_walk_dir) * walk_speed * delta / seg
				if walk_phase >= 1.0:
					walk_phase = 1.0
					_walk_dir = -1
				elif walk_phase <= 0.0:
					walk_phase = 0.0
					_walk_dir = 1
			global_position = walk_a.lerp(walk_b, walk_phase)
			_face_dir((walk_b - walk_a) * float(_walk_dir))
			if _steps == null:
				_steps = Footsteps.new(model.find_child("Skeleton3D", true, false) as Skeleton3D, self, "ground", -9.0)
			_steps.tick(delta)
	if model != null and anim == null:
		model.position.y = sin(_t + phase) * bob_amp
