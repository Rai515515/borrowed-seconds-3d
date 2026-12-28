extends Node
## Isolated test of the public score interface, including skipped beats.
var failures: int = 0

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("film music: " + label)

func _ready() -> void:
	Music.play("market")
	Music.fight(true)
	await get_tree().process_frame
	await get_tree().process_frame
	Music.duck(true)
	_check(Music.me._targets().x < -8.0 and Music.me._targets().y < -8.0, "dialogue ducks both combat stems")
	Music.duck(false)
	_check(Music.me._targets().y > -4.0, "combat stems recover from dialogue")
	Music.film("prologue")
	await get_tree().process_frame
	_check(Music.me.track == "film_prologue", "prologue track chosen")
	_check(Music.me._targets().y < -25.0, "opening is quiet")
	Music.film_beat(3)
	_check(Music.me._targets().y > -3.0, "rooftop pursuit intensifies")
	Music.film_beat(4)
	_check(Music.me._targets().x < -15.0 and Music.me._targets().y < -40.0, "memory wipe drops to near silence")
	Music.film_over()
	_check(Music.me.track == "market" and Music.me.fighting, "return restores act and combat state")
	Music.scene_over()
	_check(Music.me.track == "market", "legacy redundant close is harmless")
	Music.play("")
	Music.film("ending_table")
	Music.film_over()
	_check(Music.me.track == "", "return restores deliberately silent prior state")
	Music.play("row")
	# Fast successive transitions, including skip and nonexistent legacy films.
	for id: String in Music.FILM_CUES:
		Music.film(id)
		var name := "film_" + id
		_check(Music.me.track == name and is_instance_valid(Music.me._drums), "distinct film " + id)
		# The actual project has two imported assets for every film.
		# The lightweight standalone test skips this import assertion only.
		if DirAccess.dir_exists_absolute("res://assets/audio/music"):
			for part: String in ["_calm", "_lift"]:
				_check(ResourceLoader.exists("res://assets/audio/music/" + name + part + ".ogg"), "missing score stem " + name + part)
		Music.film_beat(999)
		_check(Music.me._targets().y > Music.SILENCE_DB, "late skip keeps valid mix " + id)
		Music.film_over()
	Music.film("legacy_test")
	_check(Music.me.track == "memory", "fallback for old test films")
	Music.film_over()
	Music.play("tower")
	await get_tree().create_timer(1.45, true).timeout
	_check(Music.me._retiring.is_empty(), "decoders retired after crossfade")
	_check(Music.me.track == "tower" and Music.me.get_child_count() <= 2, "only latest stems remain")
	print("SIM PASS film music" if failures == 0 else "SIM FAIL film music: %d" % failures)
	get_tree().quit(0 if failures == 0 else 1)
