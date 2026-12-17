## Screenshots for M5 (needs a real renderer, not --headless):
##   xvfb-run -a -s "-screen 0 1280x800x24" godot --path . --rendering-driver opengl3 --resolution 1280x800 -s tools/dev/meta_screens.gd -- out=docs/m5/img
## The start menu with starting perk and difficulty, the Unlocks page, and the run-end screen with More.
extends SceneTree

var out: String = "docs/m5/img"


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out))
	_run.call_deferred()


func _shot(name: String, frames: int = 8) -> void:
	for i: int in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://%s/%s.png" % [out, name]))
	print("shot ", name)


func _profile() -> Profile:
	var p := Profile.new()
	p.runs_started = 5
	p.runs_won = 1
	p.unlock_points = 31
	p.free_units = [&"elven_ranger", &"elven_druid"]
	p.unlocked = PackedStringArray(["castle_spy", "market", "collector"])
	p.best_difficulty[&"knight_commander"] = 0
	return p


func _run() -> void:
	NightScreen.saving = false
	RunFlow.saving = false
	RunFlow.profile = _profile()
	var menu: Control = (load("res://scenes/menus/start_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	menu.set("_profile", RunFlow.profile)
	menu.set("_perk", 6)
	menu.call("_fix_perk")
	menu.call("_fix_difficulty")
	await _shot("1_start_menu", 20)
	# The Roll of Arms opens from the start menu, over its painted backdrop (as in the game).
	(menu.get("_menu") as Control).visible = false
	(menu.get("_unlocks") as UnlocksMenu).open()
	await _shot("2_unlocks_page", 12)
	menu.queue_free()
	await process_frame
	# A lost run on night 3, then the run-end screen and its More.
	var p: Profile = _profile()
	p.tips_seen.append_array(PackedStringArray(["relics", "partner_perk"]))
	RunFlow.profile = p
	var r: RunState = RunState.start(RunFlow.content(), RunFlow.day_content(), p, &"knight_commander", 555)
	MetaRules.set_difficulty(RunFlow.meta(), r, 1, false)
	r.set_starting_perk(RunFlow.meta().starting_perk(&"collector"))
	r.relics.append_array([&"whetstones", &"old_bell"] as Array[StringName])
	r.fights_won = 12
	r.nights_survived = 2
	r.night = 3
	r.gold_log.append_array([["night pay", 8, "night 1"], ["fight", 18, "night 1"], ["win", 15, "night 1"], ["buy", -34, "night 1"], ["reroll", -6, "night 1"],
		["Treasury", -10, "day 2"], ["Hang Out", -3, "day 2"], ["night pay", 13, "night 2"], ["fight", 21, "night 2"], ["win", 14, "night 2"], ["buy", -41, "night 2"]])
	r.bond_run[&"knight_commander"] = 14
	r.bond_run[&"court_mage"] = 6
	r.phase = RunState.Phase.OVER
	RunFlow.run = r
	RunFlow.last_points = MetaRules.finish_run(RunFlow.meta(), p, r)
	RunFlow.last_free_units.clear()
	RunFlow.day = null
	var day: Node = (load("res://scenes/day/day_screen.tscn") as PackedScene).instantiate()
	root.add_child(day)
	await _shot("3_run_end", 30)
	day.set("_run_end_more", true)
	day.call("_refresh")
	await _shot("4_run_end_more", 12)
	quit()
