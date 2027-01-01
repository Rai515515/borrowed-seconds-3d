extends Node
## Synthetic stress test. Run in a 1280 x 720 project via --headless --fixed-fps 60.
const TC := preload("res://ui/touch/touch_controls.gd")
const TS := preload("res://data/touch/touch_settings.gd")
var fails := 0
var cases := 0

func require(ok: bool, label: String) -> void:
	if not ok:
		fails += 1
		if fails < 4:
			print("FAIL ", label)

func layout_case(size: Vector2, u: float, m: float, expanded: bool) -> void:
	var boxes: Array[Rect2] = []
	var bounds := Rect2(Vector2.ZERO, size).grow(-1.0)
	var layout := TC.layout(size.x, size.y, u, m, true, expanded)
	for key in layout:
		var row: Dictionary = layout[key]
		var box: Rect2
		if key == "interact":
			box = row.rect
		else:
			var radius := Vector2.ONE * float(row.r)
			box = Rect2((row.c as Vector2) - radius, 2.0 * radius)
		require(bounds.encloses(box), "Off screen %s %s" % [key, size])
		for other in boxes:
			require(not other.intersects(box), "Overlap %s %s" % [key, size])
		boxes.append(box)
	if expanded:
		require(layout.has("lock_on") and layout.has("weapon_switch") and layout.has("heal"), "Secondary actions inaccessible")
		var primary := TC.layout(size.x, size.y, u, m, true, false)
		for key in primary:
			require(primary[key] == layout[key], "Tray shifted primary %s" % key)
	cases += 1

func _ready() -> void:
	var saved := TS.to_dict()
	for vp: Vector2 in [Vector2(568, 320), Vector2(852, 320), Vector2(1024, 768), Vector2(1280, 720), Vector2(1600, 720), Vector2(1920, 720)]:
		for margin: float in [24.0, 64.0]:
			for scale: float in [0.72, 1.0, 1.08]:
				TS.button_scale = scale
				for unit: float in [5.0, 10.63, 14.0]:
					for compact: bool in [true, false]:
						TS.compact_controls = compact
						for expanded: bool in [true, false]:
							layout_case(vp, unit, margin, expanded)
	TS.from_dict(saved)
	var hero := CharacterBody3D.new()
	var enemy := Node3D.new()
	add_child(hero)
	add_child(enemy)
	var rig := preload("res://camera/camera_rig.tscn").instantiate() as CameraRig
	rig.target = hero
	add_child(rig)
	for i in 300:
		if i == 30:
			rig.lock_target = enemy
		if i == 230:
			rig.lock_target = null
		hero.velocity = Vector3(28.0 if i % 30 < 15 else -28.0, 0, 0)
		hero.position += hero.velocity / 60.0
		enemy.position = hero.position + Vector3(14.0 * sin(i * 0.06), 6.0 * sin(i * 0.04), -10.0 * cos(i * 0.06))
		await get_tree().physics_frame
		if i < 4:
			continue
		var rect := get_viewport().get_visible_rect().grow(-4.0)
		for y: float in [0.0, 1.8]:
			var point := hero.global_position + Vector3.UP * y
			require(not rig.cam.is_position_behind(point) and rect.has_point(rig.cam.unproject_position(point)), "Hero clipped %d y=%.1f" % [i,y])
	print("S9 frame: ", cases, " layouts, 296 camera frames. Failures: ", fails)
	if fails == 0:
		print("SIM PASS S9 frame")
	get_tree().quit(1 if fails else 0)
