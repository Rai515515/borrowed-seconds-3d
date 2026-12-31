extends "res://tools/playtest_bot/bot.gd"
## Camera occlusion metric: each physics frame, ray from the camera to the player's chest against the VISUAL level
## geometry (trimesh copies on layer 10). Counts frames where something visible blocks the player, ignoring hits
## closer to the camera than FADE_IGNORE (geometry that the near-fade makes see-through).
var FADE_IGNORE := 0.0
var occl_frames := 0
var total_frames := 0
var arm_short := 0
var cam: Camera3D
var arm: SpringArm3D
# Reported only (no gate): heavy zoom, how long a bad view lasts, and one-frame camera jumps.
var deep_zoom := 0
var episodes: Array[int] = []
var run_len := 0
var jumps := 0
var last_offset := Vector3.INF
# Instability, as opposed to movement: "jumps" above also counts an ordinary dodge. A whip is the view turning
# faster than WHIP_RAD_S; a pop is the arm length changing by POP_M or more in one frame (a wall snatching the lens).
const WHIP_RAD_S := 4.2            # 240 deg/s
const POP_M := 0.35
var whips := 0
var pops := 0
var max_yaw_rate := 0.0
var last_yaw := INF
var last_cut := INF
func _ready() -> void:
	skill_dodge_chance = 0.95
	reaction_jitter = 0.03
	seed_value = int(OS.get_environment("BOT_SEED")) if OS.get_environment("BOT_SEED") != "" else 11
	max_time_s = float(OS.get_environment("OCC_T")) if OS.get_environment("OCC_T") != "" else 150.0
	FADE_IGNORE = float(OS.get_environment("FADE_IGNORE")) if OS.get_environment("FADE_IGNORE") != "" else 0.0
	super()
	cam = m.get_node("CameraRig/Arm/Camera")
	arm = m.get_node("CameraRig/Arm")
	for mi in mc.level.find_children("zone_*", "MeshInstance3D", true, false):
		if String(mi.name).contains("sky"):
			continue
		var sb := StaticBody3D.new()
		sb.collision_layer = 1 << 9
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = (mi as MeshInstance3D).mesh.create_trimesh_shape()
		sb.add_child(cs)
		mi.add_child(sb)
func _physics_process(d: float) -> void:
	super(d)
	if frame < 30 or player.state_name == &"dead":
		return
	total_frames += 1
	var from := cam.global_position
	var to := player.global_position + Vector3(0, 1.2, 0)
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 << 9)
	var r := player.get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty() and from.distance_to(r["position"]) > FADE_IGNORE:
		occl_frames += 1
		if OS.get_environment("OCC_DEBUG") != "" and frame % 20 == 0:
			print("OCCAT t=%.0f %s player=%s cam=%s state=%s/%s" % [tsec, (r["collider"] as Node).get_parent().name, player.global_position.snapped(Vector3.ONE * 0.1), from.snapped(Vector3.ONE * 0.1), mc.state, player.state_name])
	var hidden := not r.is_empty() and from.distance_to(r["position"]) > FADE_IGNORE
	var pulled := arm.get_hit_length() < arm.spring_length * 0.7
	if pulled:
		arm_short += 1
	if arm.get_hit_length() < arm.spring_length * 0.4:
		deep_zoom += 1
	if hidden or pulled:
		run_len += 1
	elif run_len > 0:
		episodes.append(run_len)
		run_len = 0
	var yaw: float = (arm.get_parent() as CameraRig).yaw
	var cut := arm.spring_length - minf(arm.get_hit_length(), arm.spring_length)
	if last_yaw != INF and not get_tree().paused:
		var rate := absf(angle_difference(last_yaw, yaw)) * 60.0
		max_yaw_rate = maxf(max_yaw_rate, rate)
		if rate > WHIP_RAD_S:
			whips += 1
		if absf(cut - last_cut) >= POP_M:
			pops += 1
	last_yaw = yaw
	last_cut = cut
	var offset := from - player.global_position
	if last_offset != Vector3.INF and offset.distance_to(last_offset) > 0.25:
		jumps += 1
	last_offset = offset
	if frame % 600 == 0:
		print("OCC t=%d occluded=%.1f%% arm_pulled_in=%.1f%%" % [tsec, 100.0 * occl_frames / total_frames, 100.0 * arm_short / total_frames])
func finish() -> void:
	print("OCC FINAL occluded=%.1f%% arm_pulled_in=%.1f%% frames=%d" % [100.0 * occl_frames / maxi(total_frames, 1), 100.0 * arm_short / maxi(total_frames, 1), total_frames])
	if run_len > 0:
		episodes.append(run_len)
	var longest := 0
	var sum := 0
	for e in episodes:
		longest = maxi(longest, e)
		sum += e
	print("OCC EXTRA deep_zoom=%.1f%% episodes=%d mean_s=%.2f longest_s=%.2f jumps_per_min=%.1f" % [100.0 * deep_zoom / maxi(total_frames, 1), episodes.size(), sum / 60.0 / maxi(episodes.size(), 1), longest / 60.0, jumps * 3600.0 / maxi(total_frames, 1)])
	print("OCC STABILITY whips_per_min=%.1f pops_per_min=%.1f max_turn_deg_s=%.0f" % [whips * 3600.0 / maxi(total_frames, 1), pops * 3600.0 / maxi(total_frames, 1), rad_to_deg(max_yaw_rate)])
	super()
