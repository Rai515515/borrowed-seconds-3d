class_name JobController
extends MissionController
## One side job: a single arena with a rule. Pays when you walk out. The job id comes in as root meta "job_id".
var job: String = "rats"
var j: Dictionary
var fight_t: float = 0.0
var failed: String = ""

func _ready() -> void:
	job = String(get_tree().root.get_meta("job_id", "rats"))
	j = Jobs.LIST[job]
	waves = Jobs.waves_for(job)
	boss_enabled = false
	super()
	if j["rule"] == "fists":
		player.set_weapon(&"gauntlets")
		player.weapon_locked = true

func _headline() -> String:
	return "SIDE JOB: " + String(j["name"])

func _home() -> String:
	return j["town"]

func _physics_process(delta: float) -> void:
	super(delta)
	if state != &"arena":
		return
	fight_t += delta
	if j["rule"] == "time":
		hud.set_timer(maxf(float(j["limit"]) - fight_t, 0.0), j["limit"])
		if fight_t > float(j["limit"]) and failed == "":
			_fail("TOO SLOW")
	elif j["rule"] == "clean" and damage_taken >= float(j["limit"]) and failed == "":
		_fail("THERE IS A HOLE IN THE COAT")

func _fail(why: String) -> void:
	failed = why
	hud.show_banner(why, 2.5)

func _finish() -> void:
	hud.hide_banner_now()
	hud.set_timer(-1.0)
	if failed != "":
		hud.show_clear("%s\n\n%s\n\nNo pay this time. The job is still open." % [j["name"], failed])
		Save.model.chips += loot.earned / 2
	else:
		Save.model.chips += loot.bonus(loot.earned)
		Jobs.set_ready(job)
		hud.show_clear("%s\n\nDONE\n\nChips from the fight   %d\nGo and collect the pay   %d" % [j["name"], loot.bonus(loot.earned), j["pay"]])
	Save.write()
	hud.add_clear_button("Return to " + String(Campaign.TOWNS[_home()][0]), _go_hub)
	stats = {"failed": failed}
	mission_cleared.emit(stats)
