class_name HubStory
extends Node
## Mara's hub lines (Draft 3 H12). Text lives in data/story/hub_story.tres (PROVISIONAL).
## Beats: first visit / before Mission 1 / after first clear / after a clear with Debt left /
## random tips (telegraphs, Overclock, shop). Lines only type out in the subtitle; movement never stops.
const TEXT: StoryData = preload("res://data/story/hub_story.tres")
const TIP_ORDER: Array[String] = ["tip_telegraphs", "tip_overclock", "tip_shop"]
var hub: Node
var tip_every_s: float = 45.0
var _tip_t: float = 0.0
var _tip_next: int = 0

func setup(h: Node) -> void:
	hub = h
	if Save.model.ending != "":
		if not Save.model.talked("hub_after_" + Save.model.ending):
			_speak("after_" + Save.model.ending)
			Save.model.mark_talked("hub_after_" + Save.model.ending)
			Save.write()
		return
	var town: String = hub.town_id
	if Townsfolk.ARRIVE.has(town) and not Save.model.talked("arrived_" + town):
		hub.hub_ui.say(Townsfolk.ARRIVE[town])
		Save.model.mark_talked("arrived_" + town)
		Save.write()
		_scene.call_deferred("oru_meet" if town == "tide" else "reunion")
		return
	if Save.model.missions_cleared < 1 and not Save.model.talked("opening"):
		_play_opening()
	if Save.model.missions_cleared < 1:
		if not Save.model.talked("hub_first_visit"):
			_speak("first_visit")
			Save.model.mark_talked("hub_first_visit")
			Save.write()
		return
	if not Save.model.talked("hub_after_first"):
		_speak("after_first")
		Save.model.mark_talked("hub_after_first")
	for k in range(Campaign.ORDER.size() - 2, 0, -1):   # newest story beat first; one per visit, in the town it belongs to
		var n := int(Campaign.ORDER[k])
		if Campaign.town_of(str(n)) == town and Save.model.cleared(str(n)) and not Save.model.talked("hub_after_m%d" % n):
			_speak("after_m%d" % n)
			if SCENES.has(n):
				_scene.call_deferred(SCENES[n])
			Save.model.mark_talked("hub_after_m%d" % n)
			break
	if TimeDebt.debt > 0.01 and not Save.model.talked("hub_after_debt"):
		_speak("after_debt")
		Save.model.mark_talked("hub_after_debt")
	Save.write()

const SCENES := {2: "betrayal", 3: "home_m3", 6: "ferry_go"}

func _npc(id: String) -> HubNpc:
	return hub.people.npcs.get(id) if hub.people != null else null

## A conversation in town: Dexter is put in front of the person (behind a black screen), then the camera takes over.
func _scene(id: String) -> void:
	if Save.model.talked("scene_" + id) or not is_inside_tree():
		return
	var main: HubNpc = hub.ito
	var who := {}
	match id:
		"oru_meet", "ferry_go":
			main = _npc("oru")
			who = {"ORU": main}
		"reunion":
			main = _npc("mara_real")
			who = {"MARA": main}
		"home_m3":
			who = {"ITO": main}
			for k in {"wen": "WEN", "nilo": "NILO"}:
				if _npc(k) != null:
					who[k.to_upper()] = _npc(k)
		_:
			who = {"ITO": main}
	if main == null:
		return
	Save.model.mark_talked("scene_" + id)
	Save.write()
	var p := hub.player as Player
	who["DEXTER"] = p
	var f := main.global_basis.z
	f.y = 0
	var at := main.global_position + f.normalized() * (2.0 if main != hub.ito else 2.5)
	at.y = p.global_position.y if absf(p.global_position.y - at.y) < 0.4 else hub.ground_y(at.x, at.z) + 0.05
	TalkScene.play(hub, Scenes.of(id), who, [[p, at, main.global_position]])

## Tip timer: one tip every tip_every_s while the player is free to move.
func tick(delta: float) -> void:
	if TIP_ORDER.is_empty() or Save.model.ending != "":
		return
	_tip_t += delta
	if _tip_t >= tip_every_s:
		_tip_t = 0.0
		_say_tip()

## "Head out" / walking into the exit street: that mission's line, once.
func say_before(mission: int) -> void:
	if Save.model.ending != "":   # replays: the story has already been told
		return
	var flag := "hub_before_m%d" % mission
	if Save.model.talked(flag):
		return
	_speak("before_m%d" % mission)
	Save.model.mark_talked(flag)
	Save.write()

## Player interacts with Mara: story line first, then rotating tips.
func on_mara_talk() -> void:
	if Save.model.missions_cleared < 1:
		if not Save.model.talked("hub_met_mara"):
			_speak("before_m1")
			Save.model.mark_talked("hub_met_mara")
			Save.write()
			return
	elif TimeDebt.debt > 0.01 and not Save.model.talked("hub_met_mara_debt"):
		_speak("after_debt")
		Save.model.mark_talked("hub_met_mara_debt")
		Save.write()
		return
	_say_tip()

## Ito at the noodle stall: 2-3 lines; after the first Mission 1 clear he thanks you
## and gives one free Patch Kit, once (flag ito_thanks).
func on_ito_talk() -> void:
	if Save.model.ending != "":
		_speak("after_" + Save.model.ending)
		return
	if Save.model.cleared("2") and not Save.model.cleared("3"):
		_speak("ito_m3")
		return
	if Save.model.missions_cleared >= 1:
		if not Save.model.talked("ito_thanks"):
			_speak("ito_thanks")
			Save.model.items["patch"] = 1
			Save.model.mark_talked("ito_thanks")
			Save.write()
			return
		_speak("ito_after_m3" if Save.model.cleared("3") else "ito_after")
		return
	_speak("ito_hello")

## The hologram on the market corner: until she can come in person (after the Drowned Bank she stops using the open line).
static func mara_here() -> bool:
	return Save.model.ending == "" and not Save.model.cleared("8")

## The failed attempt on the Tower, before the very first visit; then he wakes at the noodle stall. Skippable.
func _play_opening() -> void:
	Save.model.mark_talked("opening")
	Save.write()
	var mem := (load("res://ui/memory/prologue.tscn") as PackedScene).instantiate() as MemoryPlayer
	mem.captions = TEXT.lines["opening"]
	mem.finished.connect(func(_s: bool) -> void:
		Ambience.scene_over()
		_scene("wake")
		_into_the_job())
	hub.add_child(mem)

## D10: from waking at the stall straight into the trouble there, no errand through town first.
## (Only when the hub is the running scene, so test harnesses keep theirs.)
func _into_the_job() -> void:
	if hub != get_tree().current_scene:
		return
	var talk := get_tree().get_first_node_in_group("talk_scene") as TalkScene
	if talk == null:
		return
	talk.finished.connect(func() -> void: Wipe.go(hub, "res://levels/missions/mission_01.tscn"), CONNECT_ONE_SHOT)

func _say_tip() -> void:
	if TIP_ORDER.is_empty():
		return
	var beat := TIP_ORDER[_tip_next % TIP_ORDER.size()]
	_tip_next += 1
	_speak(beat)

func _speak(beat: String) -> void:
	var lines: Array = TEXT.lines.get(beat, [])
	if lines.is_empty():
		return
	hub.hub_ui.say(lines)
