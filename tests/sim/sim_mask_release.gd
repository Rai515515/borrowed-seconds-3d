extends Node
## The Regent's dropped mask leaves his PlayerVisual and outlives it. It must not keep his flash overlay: the mask would
## glow whenever he does, and as the material's last holder it raised "Parameter material is null" when it was freed.
## Run: godot --headless --fixed-fps 60 res://tests/sim/sim_mask_release.tscn
class Catch extends Logger:
	var material_errors := 0
	func _log_error(function: String, _file: String, _line: int, _code: String, _rationale: String, _notify: bool, _type: int, _bt: Array[ScriptBacktrace]) -> void:
		if function == "material_get_instance_shader_parameters":
			material_errors += 1

## Load Clocker before its subclass: Godot 4.7.2 otherwise leaves scripts loaded at exit (as in sim_bailiff/sim_foes).
const _BASE := preload("res://enemies/clocker/clocker.gd")
var fails := 0

func check(ok: bool, msg: String) -> void:
	if not ok:
		fails += 1
		print("  FAIL ", msg)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	var log := Catch.new()
	OS.add_logger(log)
	var cam := Camera3D.new()
	add_child(cam)
	for flashing in [true, false]:
		var boss := (load("res://enemies/pawnbroker/pawnbroker.tscn") as PackedScene).instantiate() as Regent
		add_child(boss)
		boss.set_physics_process(false)
		await frames(3)
		if flashing:
			boss.visual.flash(5.0, Color.WHITE)
		await frames(3)
		var gear := boss.visual.skeleton.get_node("Gear_DEF-head")
		var mask: Array = gear.get_children()
		check(not mask.is_empty(), "there is a mask to drop")
		boss.drop_mask()
		for mi in mask:
			check((mi as MeshInstance3D).material_overlay == null, "the dropped mask has no overlay (flashing: %s)" % flashing)
		boss.queue_free()
		await frames(5)
		for mi in mask:
			if is_instance_valid(mi):
				mi.queue_free()
		await frames(5)
	check(log.material_errors == 0, "no material errors when the mask is freed (%d)" % log.material_errors)
	OS.remove_logger(log)
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
