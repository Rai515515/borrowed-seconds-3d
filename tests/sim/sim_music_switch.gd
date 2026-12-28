extends Node

func _ready() -> void:
	Music.play("market")
	Music.play("tide")
	Music.play("row")
	await get_tree().process_frame
	await get_tree().process_frame
	Music.scene("memory")
	Music.scene_over()
	Music.play("tower")
	await get_tree().process_frame
	await get_tree().process_frame
	var ok := Music.me.track == "tower" and is_instance_valid(Music.me._calm) and is_instance_valid(Music.me._drums)
	print("SIM PASS" if ok else "SIM FAIL: latest soundtrack players missing")
	get_tree().quit(0 if ok else 1)
