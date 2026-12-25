extends Node3D
## Head-and-shoulders photos of everybody who speaks, from the game's own models (transparent PNG, SHOT_OUT = folder).
## tools/ui_art/make_ui_art.py then prints them as ticket photos into assets/ui/portraits.
const OTHERS := {
	"collector": "res://enemies/collector/collector.tscn", "regent": "res://enemies/pawnbroker/pawnbroker.tscn", "frank": "res://assets/models/pawnbroker/bs3d_boss_pawnbroker.glb",
	"echo": "res://enemies/bosses/echo.tscn", "foreman": "res://enemies/bosses/foreman.tscn", "harbourmaster": "res://enemies/bosses/harbourmaster.tscn",
	"dex": "res://player/visual/player_visual.tscn", "the_girl": "res://assets/models/vignettes/bs3d_npc_memory_girl.glb"}
var cam: Camera3D

func _ready() -> void:
	Save.persist = false
	get_window().size = Vector2i(720, 720)
	get_viewport().transparent_bg = true
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_CLEAR_COLOR
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.55, 0.55, 0.65)
	e.environment.ambient_light_energy = 0.55
	add_child(e)
	RenderingServer.set_default_clear_color(Color(0, 0, 0, 0))
	for l in [[Vector3(-38, -42, 0), 2.1], [Vector3(-12, 150, 0), 1.9], [Vector3(10, 70, 0), 0.35]]:
		var d := DirectionalLight3D.new()
		d.rotation_degrees = l[0]
		d.light_energy = l[1]
		add_child(d)
	cam = Camera3D.new()
	cam.fov = 24
	add_child(cam)
	cam.current = true
	var done := {}
	for town in Townsfolk.PEOPLE:
		for p in Townsfolk.PEOPLE[town]:
			var who := ""
			for k in p["lines"]:
				who = String(p["lines"][k][0][0])
				break
			who = who.to_lower().replace(" ", "_").replace("-", "_")
			if p["id"] == "mara_real":
				who = "mara_real"
			if who == "" or done.has(who):
				continue
			done[who] = true
			var n := HubNpc.spawn(p["kind"], p.get("gear", ""))
			add_child(n)
			if p.has("tint") and GearKit.own_model(p.get("gear", "-"), "npc") == null:
				n.tint_body(p["tint"])
			await _photo(n, who)
	for s in [["ito", "ito"], ["mara", "mara"]]:
		var n2 := HubNpc.spawn(s[0])
		add_child(n2)
		await _photo(n2, s[1])
	for who in OTHERS:
		var o := (load(OTHERS[who]) as PackedScene).instantiate() as Node3D
		o.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(o)
		await _photo(o, who)
	get_tree().quit()

func _photo(n: Node3D, who: String) -> void:
	for i in 6:
		await get_tree().process_frame
	var sk := n.find_child("Skeleton3D", true, false) as Skeleton3D
	var at := n.global_position + Vector3(0, 1.6, 0)
	var f := Vector3(0, 0, 1)
	if sk != null:
		for b in sk.get_bone_count():
			if sk.get_bone_name(b).to_lower().trim_prefix("def-") == "head":
				at = sk.global_transform * sk.get_bone_global_pose(b).origin
		f = sk.global_basis.z.normalized()
	var k := sk.global_basis.y.length() if sk != null else 1.0
	at.y += 0.06 * k
	var dir := f.rotated(Vector3.UP, 0.42)
	cam.look_at_from_position(at + dir * 1.95 * k + Vector3(0, 0.10, 0), at - Vector3(0, 0.03 * k, 0))
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOT_OUT"), who])
	print("photo ", who, " ", at)
	n.queue_free()
	await get_tree().process_frame
