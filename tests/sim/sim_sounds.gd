extends Node3D
## Every sound the game asks for exists, with all its takes; every place has its bed; nothing is asked for under an old name.
## And feet: two steps for every turn of a walking clip, none when he stands.
var fails := 0

func bad(what: String) -> void:
	fails += 1
	print("FAIL ", what)

func _files(dir: String, out: Array[String]) -> void:
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with(".") and not d in ["build", "tests", "addons"]:
			_files(dir.path_join(d), out)
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))

func _ready() -> void:
	for k in Sfx.TAKES:
		for i in range(1, int(Sfx.TAKES[k]) + 1):
			if not ResourceLoader.exists(Sfx.DIR % [k, i]):
				bad("no file for %s take %d" % [k, i])
	for p in Ambience.PLACES:
		if not ResourceLoader.exists(Ambience.DIR % Ambience.PLACES[p][0]):
			bad("no bed for " + p)
		if not Sfx.TAKES.has("step_" + Ambience.PLACES[p][1]):
			bad("no steps for " + p)
	for id in Campaign.ORDER:
		if not Ambience.PLACES.has(id):
			bad("mission %s has no place" % id)
	var all: Array[String] = []
	_files("res://", all)
	var call := RegEx.create_from_string("(?:Sfx\\.play|Ambience\\.sound)\\(.*")
	var word := RegEx.create_from_string("\"([a-z_]+)\"")
	var asked := 0
	for f in all:
		for m in call.search_all(FileAccess.get_file_as_string(f)):
			for w in word.search_all(m.get_string()):
				var n := w.get_string(1)
				if n in ["step_", "ground", "gaunt", "gauntlets", "coins", "sound", "quake", "combo", "tally", "blink", "wave", "sweep", "freeze", "shots"]:
					continue
				asked += 1
				if not Sfx.TAKES.has(n):
					bad("%s asks for '%s'" % [f, n])
	for id in Scenes.S:
		for l in Scenes.S[id]:
			if l[0] == "@" and String(l[1]).begins_with("sound ") and not Sfx.TAKES.has(String(l[1]).trim_prefix("sound ")):
				bad("%s: %s" % [id, l[1]])
	for film in MemoryPlayer.HEARD:
		if not ResourceLoader.exists("res://ui/memory/%s.tscn" % film) or not ResourceLoader.exists(Ambience.DIR % MemoryPlayer.HEARD[film][0]):
			bad("film " + film)
		for i in MemoryPlayer.HEARD[film][1]:
			if not Sfx.TAKES.has(MemoryPlayer.HEARD[film][1][i]):
				bad("film %s line %d" % [film, i])
	print("sounds: %d kinds, asked for in %d places" % [Sfx.TAKES.size(), asked])
	for row in [["debtor/bs3d_hero_debtor", 1.0], ["clocker/bs3d_enemy_clocker", 1.0], ["pawnbroker/bs3d_boss_pawnbroker", 1.6], ["npc_mara_real/bs3d_npc_mara_real", 1.0]]:
		for c in [["Idle", 2.0], ["Walk", 1.4], ["Walk_Formal", 1.2], ["Jog_Fwd", 6.0], ["Sprint", 9.0]]:
			await _walk(row[0], row[1], c[0], c[1])
	print("SIM PASS" if fails == 0 else "SIM FAIL %d problems" % fails)
	get_tree().quit(0 if fails == 0 else 1)

func _walk(file: String, size: float, clip: String, speed: float) -> void:
	var v := (load("res://player/visual/player_visual.tscn") as PackedScene).instantiate() as PlayerVisual
	v.model = load("res://assets/models/%s.glb" % file)
	add_child(v)
	v.scale = Vector3.ONE * size
	v.walks_like("ground")
	v.play(StringName(clip))
	var secs := v.clip_length(StringName(clip)) * 6.0
	for i in int(secs * 60.0):
		v.position.x += speed / 60.0
		await get_tree().process_frame
	var got := v._steps.made
	var want := 0 if clip == "Idle" else 12
	print("  %-34s %-12s %2d steps in 6 turns" % [file.get_file(), clip, got])
	if absi(got - want) > (0 if want == 0 else 2):
		bad("%s %s: %d steps, wanted %d" % [file, clip, got, want])
	v.queue_free()
