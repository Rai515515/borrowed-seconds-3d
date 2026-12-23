class_name Loot
extends Node
## Chips earned this run, drops, timed power-ups and carried consumables. Child of MissionController.
static var current: Loot
static var run_items: Dictionary = {}   # consumables taken into this run
const DROP_HEALTH := 0.20
const DROP_SECOND := 0.25
var mc: MissionController
var earned: int = 0
var active: Dictionary = {}      # kind -> seconds left
var grace_given: bool = false
var _coffee_left: float = 0.0
var _capsule: TimeCapsule

func setup(controller: MissionController) -> void:
	current = self
	mc = controller
	run_items = {}
	for id in ShopData.CONSUMABLES:
		if Save.model.use_item(id):
			run_items[id] = true
	if not run_items.is_empty():
		Save.write()
	if run_items.has("tea"):
		TimeDebt.max_seconds += 4.0
		TimeDebt.earn(4.0)
	mc.player.apply_loadout()
	if run_items.has("coffee"):
		_coffee_left = 5.0
		TimeDebt.no_drain = true
		TimeDebt.set_overclock(true)
	Events.enemy_died.connect(_on_enemy_died)
	Events.courier_caught.connect(func() -> void: earned += ShopData.COURIER_BONUS)
	mc.arena_started.connect(_on_arena_started)
	mc.arena_cleared.connect(func(_a: int) -> void: clear_effects())

func _exit_tree() -> void:
	run_items = {}
	StyleMeter.decay_mult = 1.0
	TimeDebt.no_drain = false

func _on_enemy_died(e: Node) -> void:
	var c := e as Clocker
	if c == null:
		return
	earned += c.data.chips * (2 if active.has("golden") else 1)
	var root := get_tree().current_scene
	var at := c.global_position
	if c is Pinger:
		Pickup.spawn(root, Vector3(at.x, c.floor_y if c is Pinger else at.y, at.z), "second")
	elif randf() < DROP_SECOND:
		Pickup.spawn(root, at, "second")
	if c is Bailiff:
		Pickup.spawn(root, at + Vector3(0.6, 0, 0), "golden")
	if randf() < DROP_HEALTH:
		Pickup.spawn(root, at + Vector3(-0.6, 0, 0), "health")

func _on_arena_started(a: int) -> void:
	if is_instance_valid(_capsule):
		_capsule.queue_free()
	var z := mc.level.get_node("arena_%02d_zone" % (a + 1)) as Node3D
	_capsule = TimeCapsule.new()
	mc.level.add_child(_capsule)
	var at := Vector3(-4.0 if a != 1 else -6.0, z.global_position.y + 0.5, z.global_position.z - 3.0)
	for off in [Vector3.ZERO, Vector3(8, 0, 0), Vector3(0, 0, 5), Vector3(8, 0, 5), Vector3(4, 0, 2)]:
		if _free(at + off):
			at += off
			break
	at.y = mc.floor_y(at)
	_capsule.global_position = at

## Room for the crate here (not inside a stall, a wall or cover)?
func _free(at: Vector3) -> bool:
	var y := mc.floor_y(Vector3(at.x, at.y + 3.0, at.z))
	var z := mc.zones[clampi(mc.current_arena, 0, mc.zones.size() - 1)].global_position.y - 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.9, 0.8, 0.9)
	q.shape = bs
	q.transform.origin = Vector3(at.x, y + 0.5, at.z)
	q.collision_mask = CombatConsts.L_WORLD
	return absf(y - z) < 0.7 and mc.level.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

## Lucky Bolt: a quarter more Chips at the end.
func bonus(n: int) -> int:
	return int(n * 1.25) if run_items.has("charm") else n

func grace() -> void:
	if not grace_given:
		grace_given = true
		var p := mc.player
		Pickup.spawn(get_tree().current_scene, p.global_position + p.facing * 2.0, "grace")

func collect(kind: String) -> void:
	var p := mc.player
	Sfx.play(get_tree().current_scene, "pickup")
	PopText.spawn(get_tree().current_scene, p.global_position + Vector3(0, 2.2, 0), Pickup.KINDS[kind]["name"], Pickup.KINDS[kind]["color"])
	match kind:
		"health":
			p.heal(12.0)
		"second":
			TimeDebt.earn(1.0)
		_:
			active[kind] = Pickup.KINDS[kind]["time"]
			_apply()

func clear_effects() -> void:
	active.clear()
	_apply()
	get_tree().call_group("pickups", "queue_free")

func _apply() -> void:
	if is_instance_valid(mc.player):
		mc.player.attack_speed = 1.25 if active.has("rush") else 1.0
	StyleMeter.decay_mult = 0.5 if active.has("rush") else 1.0
	TimeDebt.no_drain = active.has("grace") or _coffee_left > 0.0

func _physics_process(delta: float) -> void:
	if _coffee_left > 0.0:
		_coffee_left -= delta
		if _coffee_left <= 0.0:
			_apply()
	for k in active.keys():
		active[k] -= delta
		if active[k] <= 0.0:
			active.erase(k)
			_apply()
	# Patch Kit: used by itself when you drop below a third
	var p := mc.player
	if run_items.has("patch") and p.state_name != &"dead" and p.health.current < p.health.max_health * 0.33:
		run_items.erase("patch")
		p.heal(40.0)
		PopText.spawn(get_tree().current_scene, p.global_position + Vector3(0, 2.4, 0), "PATCH KIT +40", Color(0.3, 1.0, 0.45))
