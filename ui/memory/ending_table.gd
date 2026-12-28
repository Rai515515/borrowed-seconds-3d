extends Node3D
## The last scene of the story: Ito's stall, one table, and a bowl for whoever needs it. Built from what the game already has.
const SPEAKER_AT := {0: "ITO", 1: "DEXTER", 2: "ITO", 3: "MARA", 4: "ITO", 5: "DEXTER", 7: "ORIN", 8: "ITO", 9: "MARA", 10: "DEXTER", 11: "MARA", 12: "DEXTER"}
var actors: Dictionary = {}

func caption_shown(i: int) -> void:
	var speaker: String = SPEAKER_AT.get(i, "")
	for name in actors:
		TalkScene.pose(actors[name], &"Idle_Talking" if name == speaker else &"Idle")

func _ready() -> void:
	var g := GreyLevel.new()      # only used as a builder here
	g.layout = "table"
	g.set_script(load("res://ui/memory/ending_table_set.gd"))
	g.layout = "table"
	add_child(g)
	var people := [["citizen_b", "mara_real", Vector3(-1.5, 0, -0.9), 0.0], ["citizen_a", "orin", Vector3(-0.5, 0, -0.9), 0.0],
		["citizen_b", "wife", Vector3(1.6, 0, -0.9), 0.0],
		["ito", "", Vector3(2.7, 0, -0.1), -1.5], ["citizen_a", "child", Vector3(-2.6, 0, 0.1), 1.5]]
	for p in people:
		var n: Node3D
		var dawn := "res://assets/models/npc_mara_real/bs3d_npc_mara_real_dawn.glb"
		if p[1] == "mara_real" and ResourceLoader.exists(dawn):
			var pv := (load("res://player/visual/player_visual.tscn") as PackedScene).instantiate() as PlayerVisual
			pv.model = load(dawn)
			pv.yaw_offset = 0.0
			pv.rim = false
			n = pv
		else:
			n = HubNpc.spawn(p[0], p[1])
		add_child(n)
		n.position = p[2]
		n.rotation.y = p[3]
		if p[1] == "child":
			n.scale = Vector3.ONE * 0.68
		TalkScene.pose(n, &"Idle")
		if p[1] == "mara_real":
			actors["MARA"] = n
		elif p[1] == "orin":
			actors["ORIN"] = n
		elif p[0] == "ito":
			actors["ITO"] = n
	var dexter := (load("res://player/visual/player_visual.tscn") as PackedScene).instantiate() as PlayerVisual
	dexter.yaw_offset = 0.0
	dexter.rim = false
	var dawn_dex := "res://assets/models/debtor/bs3d_hero_debtor_dawn.glb"
	if ResourceLoader.exists(dawn_dex):
		dexter.model = load(dawn_dex)
	add_child(dexter)
	dexter.position = Vector3(0.6, 0, -0.9)
	dexter.play(&"Idle")
	actors["DEXTER"] = dexter
	var warm := OmniLight3D.new()
	warm.light_color = Color(1.0, 0.75, 0.45)
	warm.light_energy = 1.35
	warm.omni_range = 9.0
	add_child(warm)
	warm.position = Vector3(0, 3.0, 1.2)
