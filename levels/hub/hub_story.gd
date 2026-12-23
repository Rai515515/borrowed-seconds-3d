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
			Save.model.mark_talked("hub_after_m%d" % n)
			break
	if TimeDebt.debt > 0.01 and not Save.model.talked("hub_after_debt"):
		_speak("after_debt")
		Save.model.mark_talked("hub_after_debt")
	Save.write()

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
	if Save.model.ending == "gift":
		_speak("after_gift")
		return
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

## Four cards on black before the very first visit. Skippable.
func _play_opening() -> void:
	Save.model.mark_talked("opening")
	Save.write()
	var mem := MemoryPlayer.new()
	mem.duration_s = 24.0
	mem.captions = TEXT.lines["opening"]
	hub.add_child(mem)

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
