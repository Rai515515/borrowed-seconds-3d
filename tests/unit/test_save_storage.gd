extends SceneTree
## Exercise actual isolated file writes, replacement and recovery (not user save.json).
const STORAGE := preload("res://core/save_storage.gd")
var failed := 0

func check(ok: bool, description: String) -> void:
	print("ok " if ok else "FAIL ", description)
	if not ok: failed += 1

func _init() -> void:
	var path := "user://qa-save-%s.json" % Time.get_ticks_usec()
	check(STORAGE.write_snapshot(path, {"chips": 20, "future": {"x": 1}}) == OK, "new atomic file")
	check(STORAGE.write_snapshot(path, {"chips": 45, "future": {"x": 1}}) == OK, "replace existing file")
	var latest: Variant = STORAGE.read_snapshot(path)
	check(latest is Dictionary and latest.get("chips") == 45.0, "latest primary wins over backup")
	# Simulate interruption before the replace: partial temp must never displace valid primary.
	var temp := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	temp.store_string("{")
	temp.close()
	check(STORAGE.read_snapshot(path).get("chips") == 45.0, "partial staging ignored")
	# Simulate a damaged primary from an external failure; restore last complete backup.
	var main := FileAccess.open(path, FileAccess.WRITE)
	main.store_string("{")
	main.close()
	var recovered: Variant = STORAGE.read_snapshot(path)
	check(recovered is Dictionary and recovered.get("chips") == 20.0 and recovered.get("future", {}).get("x") == 1.0, "corrupt primary recovers intact prior save")
	check(STORAGE.write_snapshot(path, {"chips": 60}) == OK, "new save can follow recovery")
	check(STORAGE.read_snapshot(path).get("chips") == 60.0, "recovered install writes current progress")
	for suffix in ["", ".bak", ".tmp", ".bak.tmp"]:
		DirAccess.remove_absolute(path + suffix)
	print("unit save storage ", "ok" if failed == 0 else "failed")
	quit(1 if failed else 0)
