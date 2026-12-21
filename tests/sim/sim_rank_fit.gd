extends Node
## A-02: the rank screen (text + "Return to the Night Market" button) must fit inside the 1280x720 logical
## canvas (phones are wider, never taller), and the button must be fully on screen.
## Run: godot --headless --fixed-fps 60 res://tests/sim/sim_rank_fit.tscn
var fails := 0

func check(ok: bool, msg: String) -> void:
	if ok:
		print("  ok   ", msg)
	else:
		fails += 1
		print("  FAIL ", msg)

func _ready() -> void:
	get_window().size = Vector2i(1280, 720)   # headless default is square; phones are wider than 16:9, never taller
	await get_tree().process_frame
	var m: Node = (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(m)
	for i in 5:
		await get_tree().physics_frame
	var hud: Hud = m.get_node("Hud")
	var mc: MissionController = m.get_node("MissionController")
	hud.show_clear("MISSION CLEAR        RANK A\n\nClear time      4:33\nHighest style   S\nDamage taken    189\nDebt left       0.5 s\nChips            646  (interest -72)\nSaved total      646")
	hud.add_clear_button("Return to the Night Market", mc._return_to_hub)
	for i in 6:
		await get_tree().process_frame
	var screen := Rect2(Vector2.ZERO, Vector2(1280, 720))
	var pr := hud.clear_panel.get_global_rect()
	var br := hud.clear_button.get_global_rect()
	check(hud.clear_panel.visible, "rank panel visible")
	check(screen.encloses(pr), "rank panel inside the screen (%s)" % pr)
	check(screen.encloses(br), "return button fully on screen (%s)" % br)
	print("SIM ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
