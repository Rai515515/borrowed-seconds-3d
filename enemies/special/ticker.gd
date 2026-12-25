class_name Ticker
extends Clocker
## Walking alarm-clock bomb. Runs straight at you (no attack token needed), stops, rings for a second, and goes off.
## Kill it first and it goes off where it lies: that blast only hurts its friends. Shoot it next to them.
const FUSE_RANGE := 2.1
const BLAST := 3.0
const FRIEND_DAMAGE := 60.0
var blown: bool = false

func _ready() -> void:
	super()
	strike_started.connect(func(_m: MoveData) -> void: _blow_up(true))

func _physics_process(delta: float) -> void:
	super(delta)
	if state_name == &"circle" and is_alive() and warp_left <= 0.0 and is_on_floor():
		var to := flat_to_player()
		if to.length() < FUSE_RANGE and get_player() != null and get_player().state_name != &"dead":
			change_state(&"windup", {"move": data.swipe})

## `self_lit`: the strike state has already hit the player; here only the others and the noise.
func _blow_up(self_lit: bool) -> void:
	if blown:
		return
	blown = true
	var root := get_tree().current_scene
	for i in 4:
		HitSpark.spawn(root, global_position + Vector3(randf_range(-1, 1), 0.6 + 0.4 * i, randf_range(-1, 1)), Color(1.0, 0.6, 0.25), 2.6)
	Sfx.play(root, "boom", global_position)
	Events.camera_shake_requested.emit(0.18, 0.25)
	for n in get_tree().get_nodes_in_group("clockers"):
		var c := n as Clocker
		if c == null or c == self or not c.is_alive() or c.global_position.distance_to(global_position) > BLAST:
			continue
		var i := HitInfo.new()
		i.damage = FRIEND_DAMAGE
		i.heavy = true
		i.hitstop_s = 0.05
		i.move_id = &"helm_breaker"    # a blast also breaks shields
		i.source = get_player()
		i.knockback = (c.global_position - global_position).normalized() * 6.0
		c.receive_hit(i)
	if self_lit and is_alive():
		_die(HitInfo.new())

func _die(info: HitInfo) -> void:
	super(info)
	_blow_up(false)
