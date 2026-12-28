extends RefCounted
## Atomic JSON save storage, isolated from engine state for deterministic QA.
static func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or not parser.data is Dictionary:
		return null
	return parser.data

## A previous complete snapshot is retained only as a recovery fallback.
## Never silently prefer an older backup to a valid current save.
static func read_snapshot(path: String) -> Variant:
	var data: Variant = _read_json(path)
	if data is Dictionary:
		return data
	var backup: Variant = _read_json(path + ".bak")
	if backup is Dictionary:
		push_warning("Recovered previous complete game save.")
	return backup

## Commit a full JSON record, then atomically replace the prior file.
## A crash before rename leaves the primary untouched; a corrupt primary can
## recover the last complete backup. The same user:// folder is used on web.
static func write_snapshot(path: String, data: Dictionary) -> Error:
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data))
	file.flush()
	var err := file.get_error()
	file.close()
	if err != OK:
		return err
	if not _read_json(tmp) is Dictionary:
		return ERR_FILE_CORRUPT
	if _read_json(path) is Dictionary:
		# Copy only an intact prior save. If a previous save was corrupt, keep
		# its existing valid backup rather than replacing it with the broken file.
		var bak_tmp := path + ".bak.tmp"
		err = DirAccess.copy_absolute(path, bak_tmp)
		if err != OK:
			return err
		err = DirAccess.rename_absolute(bak_tmp, path + ".bak")
		if err != OK:
			return err
	return DirAccess.rename_absolute(tmp, path)

