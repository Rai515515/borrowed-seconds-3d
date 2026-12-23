class_name FairPlay
extends Node
## Keeps a fight a fight. Child of MissionController; looks around twice a second while an arena is running.
##  - an enemy that ends up outside the arena, under it or stuck in the sky comes back at a spawn point;
##  - standing where nobody can walk to you (on a stall, a crate, a wall) is not safe: after a moment they throw things.
const LOOK_S := 0.5
const PERCH_S := 2.5          # this long out of reach is fine (a jump, a breather)
const THROW_EVERY := 1.8
const THROWERS := 2
const LOST_S := 1.0
const THROW: MoveData = preload("res://data/enemies/pinger_orb.tres")
var mc: MissionController
var perched: float = 0.0
var throws: int = 0
var returned: int = 0
var _look_t: float = 0.0
var _throw_t: float = 0.0
var _lost: Dictionary = {}     # enemy id -> seconds out of bounds

func setup(controller: MissionController) -> void:
	mc = controller

func _physics_process(delta: float) -> void:
	if mc == null or mc.state != &"arena":
		perched = 0.0
		return
	_look_t -= delta
	if _look_t > 0.0:
		return
	_look_t = LOOK_S
	var foes: Array[Clocker] = []
	for n in get_tree().get_nodes_in_group("clockers"):
		var c := n as Clocker
		if c != null and c.is_alive() and not c is Courier and not mc.story.extras.has(c):
			foes.append(c)
	_bring_back(foes)
	_no_safe_spot(foes)

# ---------- lost enemies ----------
func in_bounds(p: Vector3) -> bool:
	var z := mc.zones[mc.current_arena]
	var half := ((z.get_child(0) as CollisionShape3D).shape as BoxShape3D).size * 0.5
	var d := p - z.global_position
	# the zone box stops about 2.5 m short of the walls
	return absf(d.x) <= half.x + 2.9 and absf(d.z) <= half.z + 2.9 and d.y > -4.5 and d.y < 11.0

func _bring_back(foes: Array[Clocker]) -> void:
	var ms := mc.spawner.markers_for(mc.current_arena)
	for c in foes:
		var id := c.get_instance_id()
		if in_bounds(c.global_position):
			_lost.erase(id)
			continue
		_lost[id] = float(_lost.get(id, 0.0)) + LOOK_S
		if _lost[id] < LOST_S:
			continue
		_lost.erase(id)
		returned += 1
		c.velocity = Vector3.ZERO
		c.global_position = (ms[returned % ms.size()].global_position if c is not Collector else (c as Collector).centre) + Vector3(0, 0.05, 0)
		c.warp_in(0.5)

# ---------- no safe spots ----------
func reachable(from: Clocker) -> bool:
	var p := mc.player.global_position
	var map := from.agent.get_navigation_map()
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return true
	var path := NavigationServer3D.map_get_path(map, from.global_position, p, true)
	if path.is_empty():
		return true
	var end := path[path.size() - 1]
	return absf(end.y - p.y) < 0.9 and Vector2(end.x - p.x, end.z - p.z).length() < 2.0

func _no_safe_spot(foes: Array[Clocker]) -> void:
	var ground := foes.filter(func(c: Clocker) -> bool: return not c is Pinger and c.is_on_floor() and c.warp_left <= 0.0)
	var pl := mc.player
	if ground.is_empty() or pl.state_name == &"dead":
		perched = 0.0
		return
	if not pl.is_on_floor():
		return    # hopping on the spot does not reset the clock
	if reachable(ground[0]):
		perched = 0.0
		return
	perched += LOOK_S
	if perched < PERCH_S:
		return
	mc.story.say("perch")
	_throw_t -= LOOK_S
	if _throw_t > 0.0:
		return
	_throw_t = THROW_EVERY
	ground.shuffle()
	for c in ground.slice(0, THROWERS):
		var from: Vector3 = c.global_position + Vector3(0, 1.3, 0)
		var o := Orb.spawn(get_tree().current_scene, from, (pl.global_position + Vector3(0, 1.0, 0) - from).normalized(), THROW, c)
		o.speed = 10.0
		o.lobbed = true
		throws += 1
