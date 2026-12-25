class_name TownsPeople
extends Node
## Puts Townsfolk into a town, lets you talk, trade, take side jobs and travel. Child of the hub scene.
var hub: Node
var town: String
var npcs: Dictionary = {}       # id -> HubNpc
var info: Dictionary = {}       # id -> its Townsfolk entry
var marks: Dictionary = {}      # id -> "!" label

func setup(h: Node, town_id: String) -> void:
	hub = h
	town = town_id
	for p in Townsfolk.PEOPLE[town]:
		if not Townsfolk.here(p):
			continue
		var n := HubNpc.spawn(p["kind"], p.get("gear", ""))
		hub.add_child(n)
		n.global_position = Vector3(p["at"][0], hub.ground_y(p["at"][0], p["at"][1]), p["at"][1])
		n.scale = Vector3.ONE * float(p.get("scale", 1.0))
		if p.has("tint") and GearKit.own_model(p.get("gear", "-"), "npc") == null:
			n.tint_body(p["tint"])
		if p.has("clip"):
			n.play_clip(StringName(p["clip"]))
		n.face_point(Vector3(0, 0, n.global_position.z * 0.6))
		npcs[p["id"]] = n
		info[p["id"]] = p
		var label: String = p["name"]
		if p.has("store"):
			label += "  (" + String(ShopData.STORES[p["store"]]["name"]).capitalize() + ")"
		elif p.get("travel", false):
			label += "  (travel)"
		hub.add_interact(StringName("npc_" + p["id"]), label, n, 2.15 * float(p.get("scale", 1.0)))
		var l := Label3D.new()
		l.text = "!"
		l.font = load("res://assets/fonts/BorrowedTime-Display.ttf")
		l.font_size = 110
		l.pixel_size = 0.005
		l.outline_size = 24
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.modulate = Color(1.0, 0.8, 0.25)
		hub.add_child(l)
		l.global_position = n.global_position + Vector3(0, 2.6 * float(p.get("scale", 1.0)), 0)
		marks[p["id"]] = l
	refresh()

## Side job this person has something to do with right now, or "".
func job_of(who: String) -> String:
	for id in Jobs.LIST:
		var j: Dictionary = Jobs.LIST[id]
		if j["giver"] == who and (j["town"] == town):
			if Jobs.offered(id) or Jobs.state(id) in ["open", "ready"]:
				return id
		if j.get("to", "") == who.trim_suffix("_m") and Jobs.state(id) == "open":
			return id
	return ""

func refresh() -> void:
	for who in marks:
		var id := job_of(who)
		var show: bool = id != "" and (Jobs.offered(id) or Jobs.state(id) == "ready" or Jobs.ready_to_pay(id) or Jobs.LIST[id].get("to", "") == who.trim_suffix("_m"))
		(marks[who] as Label3D).visible = show

func talk(who: String) -> void:
	var p: Dictionary = info[who]
	(npcs[who] as HubNpc).face_point(hub.player.global_position)
	if _job(who):
		refresh()
		return
	var lines := Townsfolk.lines_for(p)
	hub.hub_ui.say_now(lines)
	if p.get("travel", false):
		hub.open_travel()
	elif p.has("store"):
		hub.open_store(p["store"])

## True when the talk was about a job.
func _job(who: String) -> bool:
	var id := job_of(who)
	if id == "":
		return false
	var j: Dictionary = Jobs.LIST[id]
	if j.get("to", "") == who.trim_suffix("_m") and Jobs.state(id) == "open":
		hub.hub_ui.say_now(j["got"])
		Jobs.set_ready(id)
		return true
	if Jobs.state(id) == "ready" or Jobs.ready_to_pay(id):
		hub.hub_ui.say_now(j["done"])
		Jobs.pay(id)
		hub.toast("%s  +%d CHIPS" % [j["name"], j["pay"]])
		return true
	var fight: bool = j["kind"] == "fight"
	if Jobs.state(id) == "open" and not fight:
		if info[who].has("store") or info[who].get("travel", false):
			return false
		hub.hub_ui.say_now(Townsfolk.lines_for(info[who]))
		return true
	hub.ask("%s\n\n%s\n\nPay: %d Chips" % [j["name"], j["ask"], j["pay"]], "Go now" if fight else "I will do it", func() -> void:
		Jobs.take(id)
		refresh()
		if fight:
			hub.start_job(id))
	return true
