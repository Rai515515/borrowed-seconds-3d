class_name OvertimeController
extends MissionController
## OVERTIME: one arena, endless floors of 5 waves. Every cleared floor banks its Chips and heals a little, so leaving
## (pause menu) never loses anything. Dying ends the run. Best floor is saved and shown over the hub gate.
const WAVES_PER_FLOOR := 5
const REST_S := 5.0
## What each type costs from a wave's budget, and the floor it first shows up on.
const POOL := {"clocker": [2, 1], "rusher": [2, 1], "pinger": [2, 1], "winder": [3, 2], "bailiff": [5, 3], "ticker": [2, 2], "harpooner": [3, 2], "cuckoo": [3, 3],
	"deckhand": [5, 4], "mender": [4, 4], "skipper": [4, 5], "lancer": [5, 6], "clocker+": [6, 5], "deckhand+": [9, 7]}
var floor_n: int = 1
var banked: int = 0
var start_best: int = 0
var sign_l: Label3D

func _ready() -> void:
	start_best = Save.model.best_floor
	waves = make_floor(1)
	boss_enabled = false
	super()
	sign_l = Label3D.new()
	sign_l.font = Ui.TITLE
	sign_l.font_size = 160
	sign_l.pixel_size = 0.008
	sign_l.outline_size = 24
	sign_l.modulate = Color(1.0, 0.45, 0.7)
	level.add_child(sign_l)
	var m := level.get_node_or_null("overtime_display") as Node3D
	if m != null:
		sign_l.global_position = m.global_position
	_show_floor()

## Deterministic size, random mix: budget grows with floor and wave; enemies get 12 % more HP per floor.
static func make_floor(n: int) -> MissionWaves:
	var w := MissionWaves.new()
	w.hold_arena = -1
	w.hp_mult = 1.0 + 0.12 * (n - 1)
	var list: Array = []
	for k in WAVES_PER_FLOOR:
		var budget := 5 + k + 2 * mini(n - 1, 6)
		var types: PackedStringArray = []
		while budget >= 2 and types.size() < w.max_alive:
			var can: Array = POOL.keys().filter(func(t: String) -> bool: return POOL[t][0] <= budget and POOL[t][1] <= n)
			var pick: String = can[randi() % can.size()]
			types.append(pick)
			budget -= POOL[pick][0]
		list.append(types)
	w.arenas = [list]
	return w

func _show_floor() -> void:
	sign_l.text = "FLOOR %d" % floor_n

func _on_arena_finished(arena: int) -> void:
	arena_cleared.emit(arena)
	Save.model.best_floor = maxi(Save.model.best_floor, floor_n)
	bank()
	hud.show_banner("FLOOR %d CLEAR" % floor_n, 2.5)
	player.heal(30.0)
	TimeDebt.earn(3.0)
	floor_n += 1
	_show_floor()
	var tok := floor_n
	await get_tree().create_timer(REST_S, false).timeout
	if state == &"arena" and tok == floor_n and is_inside_tree():
		spawner.waves = make_floor(floor_n)
		hud.show_banner("FLOOR %d" % floor_n, 1.5)
		spawner.start_arena(0)

func bank() -> void:
	Save.model.chips += loot.earned
	banked += loot.earned
	loot.earned = 0
	Save.write()

func _on_player_respawned() -> void:
	if state != &"arena":
		return
	state = &"done"
	spawner.stop()
	spawner.clear_all()
	bank()
	hud.hide_banner_now()
	hud.show_clear("OVERTIME ENDS        FLOOR %d\n\nFloors cleared   %d\nBest floor       %d%s\nChips banked     %d" % [
		floor_n, floor_n - 1, Save.model.best_floor, "   NEW BEST" if Save.model.best_floor > start_best else "", banked])
	hud.add_clear_button("Return to the Night Market", _go_hub)
	mission_cleared.emit({"floor": floor_n})
