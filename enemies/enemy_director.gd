class_name EnemyDirector
extends Node
## Hands out attack tokens: at most `max_tokens` enemies attack at once, the rest circle (docs/TECH_SPEC.md).
## A plain node inside the level scene. Enemies ask with request_token(self) and give it back with release_token(self).
@export var max_tokens: int = 2
## Safety: a token is taken back after this long (an enemy that got stuck or was freed).
@export var token_timeout_s: float = 6.0
## Ranged attacks (Pinger orbs) have their own single token; only one Bailiff may charge a slam at a time.
var ranged_holder: int = 0
var slam_holder: int = 0
var holders: Dictionary = {}   # instance_id -> seconds held
var peak_tokens: int = 0
var grants: int = 0

func _ready() -> void:
	add_to_group("enemy_director")

func tokens_out() -> int:
	return holders.size()

func request_token(e: Object) -> bool:
	var id := e.get_instance_id()
	if holders.has(id):
		return true
	if holders.size() >= max_tokens:
		return false
	holders[id] = 0.0
	grants += 1
	peak_tokens = maxi(peak_tokens, holders.size())
	return true

func release_token(e: Object) -> void:
	var id := e.get_instance_id()
	holders.erase(id)
	if ranged_holder == id:
		ranged_holder = 0
	if slam_holder == id:
		slam_holder = 0

func request_ranged(e: Object) -> bool:
	if ranged_holder != 0 and ranged_holder != e.get_instance_id() and is_instance_id_valid(ranged_holder):
		return false
	ranged_holder = e.get_instance_id()
	return true

func request_slam(e: Object) -> bool:
	if slam_holder != 0 and slam_holder != e.get_instance_id() and is_instance_id_valid(slam_holder):
		return false
	slam_holder = e.get_instance_id()
	return true

func has_token(e: Object) -> bool:
	return holders.has(e.get_instance_id())

func _physics_process(delta: float) -> void:
	for id in holders.keys():
		holders[id] += delta
		if not is_instance_id_valid(id) or holders[id] > token_timeout_s:
			holders.erase(id)
