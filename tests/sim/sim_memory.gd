extends Node
## Memory scene: plays to the end by itself, skips on a key / tap release, a button held from before does not
## skip it, and afterwards no input is left pressed and the pause state is back.
const SCENE := preload("res://ui/memory/memory_m1.tscn")

var fails: Array[String] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	get_tree().paused = false
	for f in fails:
		print("SIM FAIL: ", f)
	if fails.is_empty():
		print("SIM PASS memory")
	get_tree().quit(0 if fails.is_empty() else 1)

func check(ok: bool, what: String) -> void:
	if not ok:
		fails.append(what)

func _start() -> Array:
	var mem: MemoryPlayer = SCENE.instantiate()
	var done: Array = []
	mem.finished.connect(func(s: bool): done.append(s))
	add_child(mem)
	return [mem, done]

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _key(pressed: bool, code: Key = KEY_SPACE) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)

func _touch(pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = Vector2(100, 100)
	e.pressed = pressed
	Input.parse_input_event(e)

func _clean(tag: String) -> void:
	for a in InputMap.get_actions():
		if Input.is_action_pressed(a):
			check(false, "%s: action %s stuck" % [tag, a])
	check(not Input.is_key_pressed(KEY_SPACE), tag + ": space stuck")
	check(not get_tree().paused, tag + ": tree left paused")

func _run() -> void:
	# 1) plays to the end
	var r := _start()
	check(get_tree().paused, "game not paused while the memory plays")
	var frames := 0
	while r[1].is_empty() and frames < 1000:
		await get_tree().process_frame
		frames += 1
	check(r[1] == [false], "did not finish by itself: %s" % [r[1]])
	check(frames > 600 and frames < 900, "length %d frames, want 10-15 s" % frames)
	await _frames(5)
	check(not is_instance_valid(r[0]), "player not freed")
	_clean("finish")
	# 2) key skip, and 3) tap skip
	for how in [_key, _touch]:
		r = _start()
		await _frames(40)
		how.call(true)
		await _frames(3)
		check(r[1].is_empty(), "skipped on press, before release")
		how.call(false)
		await _frames(3)
		check(r[1] == [true], "did not skip: %s" % [r[1]])
		_clean("skip")
	# 4) a key already held when it starts does not skip it
	_key(true)
	await _frames(3)
	r = _start()
	await _frames(40)
	_key(false)
	await _frames(3)
	check(r[1].is_empty(), "release of an older press skipped it")
	r[0].queue_free()
	get_tree().paused = false

	# 5) A held skip action may request a skip, but must not unpause gameplay
	# while its triggering key (or another tracked key) is still held.
	r = _start()
	await _frames(40)
	_key(true)
	_key(true, KEY_J)
	await _frames(60)
	check(r[1].is_empty() and get_tree().paused and r[0]._skip_on_release, "long hold resumed before key release")
	_key(false)
	await _frames(3)
	check(r[1].is_empty() and get_tree().paused, "long hold resumed before second key release")
	_key(false, KEY_J)
	await _frames(3)
	check(r[1] == [true], "long hold did not skip on release")
	_clean("long hold")
	# 6) Desktop Escape behaves the same way and cannot open the game pause
	# menu with the same press.
	r = _start()
	await _frames(40)
	_key(true, KEY_ESCAPE)
	await _frames(3)
	check(r[1].is_empty() and get_tree().paused, "Escape finished on press")
	_key(false, KEY_ESCAPE)
	await _frames(3)
	check(r[1] == [true], "Escape release did not skip")
	_clean("Escape")
	# 7) A lost browser focus cannot trap the film behind a missing key-up.
	r = _start()
	await _frames(40)
	_key(true)
	await _frames(3)
	r[0].notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_key(false)
	await _frames(3)
	check(r[1].is_empty() and r[0]._pressed.is_empty(), "focus loss left stale input")
	r[0]._end(false)
	await _frames(3)
	_clean("focus loss")
