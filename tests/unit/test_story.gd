extends SceneTree
## The story's own rules (script of 25 Dec 2026, Part III): Frank stays unknown until the mask is off, names, no old plot left.
const LATE := ["mission_05"]
var fails := 0

func bad(what: String) -> void:
	fails += 1
	print("FAIL ", what)

func _init() -> void:
	var secret := RegEx.create_from_string("(?i)frank|\\bfather\\b|\\bdad\\b")
	var old := RegEx.create_from_string("\\bDex\\b|(?i)pawnbroker|debtor|warden")
	var hidden := true
	var words := 0
	for id in Scenes.S:
		if id == "m5_reveal":
			hidden = false
		for l in Scenes.S[id]:
			words += String(l[1]).split(" ").size()
			if hidden and secret.search(l[0] + " " + l[1]) != null and not (id == "m1_after" and l[1] == "And our father?"):
				bad("%s gives Frank away: %s" % [id, l])
			if old.search(l[1]) != null:
				bad("%s: old name or plot: %s" % [id, l])
			if String(l[1]).length() > 170:
				bad("%s: line too long for the box: %s" % [id, l[1]])
	for f in DirAccess.get_files_at("res://data/story"):
		if not f.ends_with(".tres"):
			continue
		var t := FileAccess.get_file_as_string("res://data/story/" + f)
		if old.search(t) != null:
			bad("%s: old name or plot: %s" % [f, old.search(t).get_string()])
		if not LATE.has(f.trim_suffix("_story.tres")) and secret.search(t) != null:
			bad("%s gives Frank away" % f)
	for f in ["res://data/townsfolk.gd", "res://data/jobs.gd", "res://levels/missions/set_pieces.gd"]:
		var t := FileAccess.get_file_as_string(f)
		if old.search(t) != null or secret.search(t) != null:
			bad("%s: %s" % [f, (old.search(t) if old.search(t) != null else secret.search(t)).get_string()])
	for beat in ["m5_boss"]:
		for l in Scenes.S[beat]:
			if l[0] == "FRANK":
				bad("he is called FRANK before the mask is off")
	print("story words in conversations: ", words)
	print("test_story ", "PASS" if fails == 0 else "%d problems" % fails)
	quit(0 if fails == 0 else 1)
