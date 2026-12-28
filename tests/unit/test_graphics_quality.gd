extends SceneTree
var fails := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		fails += 1
		push_error("FAIL " + message)

func _init() -> void:
	check(GraphicsQuality.initial_scale(GraphicsQuality.BALANCED, true) == 0.8, "web balanced starts at 80% 3D scale")
	check(GraphicsQuality.initial_scale(GraphicsQuality.BALANCED, false) == 1.0, "native baseline preserved")
	check(GraphicsQuality.initial_scale(GraphicsQuality.PERFORMANCE, true) == 0.65, "performance scale")
	check(GraphicsQuality.initial_scale(GraphicsQuality.QUALITY, true) == 1.0, "quality scale")
	check(GraphicsQuality.auto_step(0.8, 1, 0) == 0.8, "single slow window does not resize")
	check(is_equal_approx(GraphicsQuality.auto_step(0.8, 2, 0), 0.74), "two slow windows reduce fill")
	check(GraphicsQuality.auto_step(0.62, 20, 0) == 0.62, "never fall below quality floor")
	check(GraphicsQuality.auto_step(0.68, 0, 5) == 0.68, "single fast burst does not resize")
	check(is_equal_approx(GraphicsQuality.auto_step(0.68, 0, 6), 0.74), "sustained recovery increases fill")
	check(GraphicsQuality.auto_step(0.8, 0, 9) == 0.8, "never exceed balanced ceiling")

	var scene := Node3D.new()
	var light := OmniLight3D.new()
	light.light_energy = 4.0
	scene.add_child(light)
	var rain := MeshInstance3D.new()
	rain.name = "Rain0"
	scene.add_child(rain)
	var env := Environment.new()
	env.glow_enabled = true
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = env
	scene.add_child(world)
	GraphicsQuality.set_mode(GraphicsQuality.PERFORMANCE)
	GraphicsQuality.configure_world(scene)
	check(GraphicsQuality.label() == "Performance", "mode label")
	check(light.light_energy <= 1.351, "environmental lights limited")
	check(not rain.visible, "performance avoids rain fill")
	check(not world.environment.glow_enabled, "performance omits glow")
	check(env.glow_enabled, "shared authored environment untouched")
	GraphicsQuality.cycle()
	GraphicsQuality.configure_world(scene)
	check(GraphicsQuality.label() == "Quality", "mode cycling")
	check(rain.visible and world.environment.glow_enabled, "quality restores decorative effects")
	GraphicsQuality.cycle()
	check(GraphicsQuality.label() == "Balanced", "cycle returns to default")
	scene.free()
	if fails == 0:
		print("unit graphics_quality ok")
	quit(1 if fails > 0 else 0)
