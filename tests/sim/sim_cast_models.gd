extends Node
## Drive the actual wear, wardrobe, film and M1 character entry points; don't compare screenshots in place of bindings.
var failures: Array[String] = []
var checks := 0

func ck(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		failures.append(reason)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.persist = false
	var scene := load("res://player/visual/player_visual.tscn") as PackedScene
	var movie := scene.instantiate() as PlayerVisual
	movie.rim = false
	add_child(movie)
	var mi := movie._meshes[0]
	var base := mi.mesh.surface_get_material(0) as StandardMaterial3D
	var old_rim := base.rim_enabled
	var old_power := base.emission_energy_multiplier
	var game := scene.instantiate() as PlayerVisual
	add_child(game)
	game.boost_readability()
	game.coat_colour(Color(0.65,0.8,0.72))
	game.coat_colour(Color.WHITE)
	ck(base.rim_enabled == old_rim and is_equal_approx(base.emission_energy_multiplier,old_power),"gameplay mutated an imported cinematic material")
	ck(mi.get_active_material(0) == base,"rimless film figure inherited a gameplay override")
	ck(game._meshes[0].get_active_material(0) != base, "reverting a coat stripped isolated gameplay shading")
	for vis in [movie, game]:
		var trim := vis.find_child("FittedGarment",true,false) as MeshInstance3D
		ck(trim != null and trim.skin != null and trim.mesh.get_surface_count() == 1,"missing single-surface skinned detailing")
		if trim != null:
			ck(trim.get_node(trim.skeleton) == vis.skeleton,"detail follows wrong skeleton")
			for b in trim.skin.get_bind_count():
				ck(vis.skeleton.find_bone(trim.skin.get_bind_name(b)) >= 0,"detail unmapped bind")
		vis.play(&"Walk")
		vis.anim.advance(0.3)
	var m := HubNpc.spawn("mara_real")
	add_child(m)
	ck(m.find_child("FittedGarment",true,false) != null,"real Mara lost workwear trim")
	# Imported market windows remain pristine for title/cinematics, while M1 receives the softer look.
	var market := (load("res://assets/models/mission1/bs3d_level_mission1.glb") as PackedScene).instantiate() as Node3D
	var checked_sign := false
	CameraRig.setup_level_fade(market)
	for item in market.find_children("*","MeshInstance3D",true,false):
		var shown := item as MeshInstance3D
		for slot in shown.mesh.get_surface_count():
			var source := shown.mesh.surface_get_material(slot) as StandardMaterial3D
			if source != null and source.resource_name=="env_glow":
				var actual := shown.get_active_material(slot) as StandardMaterial3D
				ck(actual != source and actual.emission_energy_multiplier <= 0.6801,"market window uses ungraded source (active %.3f, source %.3f, emissive %s)" % [actual.emission_energy_multiplier,source.emission_energy_multiplier,source.emission_enabled])
				ck(source.distance_fade_mode == BaseMaterial3D.DISTANCE_FADE_DISABLED,"world/camera fade escaped into source model")
				checked_sign = true
				break
		if checked_sign:break
	ck(checked_sign,"checked a production M1 light panel")
	market.free()
	var roles := {
		"res://ui/memory/memory_workshop.tscn": ["young_dexter", "young_orin", "young_mara"],
		"res://ui/memory/ending_extra.tscn": ["extra_frank","extra_nilo"]}
	for key in roles:
		var film := (load(key) as PackedScene).instantiate() as MemoryPlayer
		film.captions = (load("res://data/story/mission_10_story.tres") as StoryData).memory_lines if key.contains("workshop") else (load("res://data/story/mission_05_story.tres") as StoryData).lines["ending_extra"]
		add_child(film)
		for role in roles[key]:
			var n := (film._direction.get("actors") as Dictionary).get(role) as Node3D
			ck(n != null,"missing role "+role)
			if n == null:continue
			if role == "extra_frank":
				ck(n is PlayerVisual and (n as PlayerVisual).model.resource_path.ends_with("bs3d_frank_dawn.glb"),"epilogue uses hostile crowned boss")
				for body in (n as PlayerVisual)._meshes:
					for si in body.mesh.get_surface_count():
						var sm := body.mesh.surface_get_material(si)
						ck(sm == null or sm.resource_name != "telegraph_glow","civilian Frank still has floating boss FX")
			else:
				ck(n.scale.y < 0.82 and n.scale.y > 0.55,"a film child rendered adult-sized: "+role)
				if role in ["young_dexter","young_orin"]:
					ck((n as HubNpc).model.scene_file_path.ends_with("bs3d_%s.glb" % role),"siblings still share someone else's model")
		if key.contains("ending_extra"):
			film.t = lerpf(film._starts[4], film._starts[5], 0.5)
			film._update()
			for role in ["extra_frank","extra_nilo"]:
				var actor := (film._direction.get("actors") as Dictionary)[role] as Node3D
				var sk := actor.find_child("Skeleton3D",true,false) as Skeleton3D
				var head := sk.find_bone("DEF-head")
				ck(head >= 0, "cannot check the face of " + role)
				if head >= 0:
					var world := sk.global_transform * sk.get_bone_global_pose(head).origin + Vector3.UP*0.06
					var uv := film._cam.unproject_position(world) / film._cam.get_viewport().get_visible_rect().size
					ck(uv.x>0.05 and uv.x<0.95 and uv.y>0.06 and uv.y<0.76,"epilogue face clipped or in captions: %s at %s" % [role,uv])
		film._end(true)
		await get_tree().process_frame
	var level := (load("res://levels/missions/mission_01.tscn") as PackedScene).instantiate()
	add_child(level)
	var mc := level.get_node("MissionController") as MissionController
	var ito := mc.story.ito
	ck(ito != null and ito.model.resource_path.ends_with("/bs3d_npc_ito.glb"),"Mission 1 Ito isn't the production vendor")
	for f in failures:print("SIM FAIL: ",f)
	if failures.is_empty():print("SIM PASS cast models: ",checks," checks")
	get_tree().quit(0 if failures.is_empty() else 1)
