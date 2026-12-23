extends Node
## Art batch B1: the Debtor plays the reworked P5_ clips and the coat springs move without blowing up.
var player: Player
var frame := 0
var fails := 0
var skel: Skeleton3D
var springs: CoatSprings
var moved := 0.0
var worst := 0.0

func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
		print("FAIL ", what)

func _ready() -> void:
	var m: Node = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	player = m.get_node("Player")
	player.input.simulated = true
	skel = player.visual.skeleton
	for c in skel.get_children():
		if c is CoatSprings:
			springs = c
	ok(skel.get_bone_count() == 69, "69 bones")
	ok(springs != null and springs.setting_count == 4, "4 coat chains")
	for clip: StringName in [&"Idle", &"Jog_Fwd", &"Roll", &"Sword_Attack", &"U2_Sword_Regular_A", &"U2_Sword_Regular_A_Rec",
			&"U2_Sword_Regular_B", &"U2_Sword_Regular_B_Rec", &"U2_Sword_Regular_C"]:
		ok(String(player.visual._key(clip)) == "p5/P5_" + clip, "reworked clip for " + clip)
	ok(player.visual.has_clip(&"Jump_Start") or player.visual.has_clip(&"Jump"), "old clips still there")
	skel.skeleton_updated.connect(_measure)

func _measure() -> void:
	for chain: String in CoatSprings.CHAINS:
		var b := skel.find_bone(chain + "_2")
		var q := skel.get_bone_pose_rotation(b)
		moved = maxf(moved, q.angle_to(skel.get_bone_rest(b).basis.get_rotation_quaternion()))
		var root := skel.get_bone_global_pose(skel.find_bone(chain + "_1")).origin
		var tip := skel.get_bone_global_pose(skel.find_bone(chain + "_3")).origin
		worst = maxf(worst, root.distance_to(tip))

func _physics_process(_d: float) -> void:
	frame += 1
	match frame:
		90: ok(String(player.visual.anim.current_animation) == "p5/P5_Idle", "idle plays P5, got " + player.visual.anim.current_animation)
		91: player.input.sim_move = Vector2(0, -1)
		150:
			ok(String(player.visual.anim.current_animation) == "p5/P5_Jog_Fwd", "jog plays P5, got " + player.visual.anim.current_animation)
			player.input.sim_move = Vector2.ZERO
		210:
			ok(moved > 0.02, "coat chain moves (%.3f rad)" % moved)
			ok(worst > 0.0 and worst < 1.2, "coat chain stays attached (%.2f m)" % worst)
			print("SIM PASS" if fails == 0 else "SIM FAIL %d" % fails)
			get_tree().quit(0 if fails == 0 else 1)
