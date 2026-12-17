## Takes the day-phase screenshots (needs a real renderer, not --headless):
##   xvfb-run -a -s "-screen 0 1280x800x24" godot --path . --rendering-driver opengl3 --resolution 1280x800 -s tools/dev/day_screens.gd -- out=docs/m3/img
## Plays a run by script: night 1 (bought by a simple bot), the night-end "Run saved" banner, then day 2
## with an event, the day shop's two tabs, a Scout, and Start Night into night 2.
extends SceneTree

var out: String = "docs/m3/img"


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
	var img: Image = root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://%s/%s.png" % [out, name]))
	print("shot ", name)


func _bot_night(ns: NightState) -> void:
	while not ns.is_over():
		for s: int in ns.shop.size():
			if ns.shop[s] != null and ns.gold >= ns.shop[s].cost and ns.board.size() < ns.board_limit():
				ns.buy(s)
		var setup: FightSetup = ns.ready_up()
		if setup == null:
			setup = ns.ready_up()
		ns.finish_fight(CombatSim.new(setup).run())


func _run() -> void:
	NightScreen.saving = false
	RunFlow.saving = false
	# Start menu with the run rows.
	var menu: Node = (load("res://scenes/menus/start_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _shot("01_start_menu", 20)
	menu.queue_free()
	await process_frame
	# Run 3 (events on), Isolde. Night 1 played by the bot, shown at its end.
	var p := Profile.new()
	p.runs_started = 2
	RunFlow.profile = p
	RunFlow.run = RunState.start(RunFlow.content(), RunFlow.day_content(), p, &"knight_commander", 31337)
	RunFlow.run.phase = RunState.Phase.NIGHT
	var seed_ok: bool = false
	var ns: NightState
	for s: int in range(31337, 31437):
		RunFlow.run.run_seed = s
		ns = NightState.new(RunFlow.run.content, RunFlow.run.night_options())
		_bot_night(ns)
		if not ns.castle.is_fallen():
			# Want a seed whose day 2 has an event, for the picture.
			var probe: RunState = RunState.from_dict(RunFlow.run.content, RunFlow.run.day_content, RunFlow.run.to_dict())
			probe.finish_night(ns)
			if DayState.new(probe).event != null:
				seed_ok = true
				break
	print("seed ", RunFlow.run.run_seed, " ok ", seed_ok)
	NightScreen.pending_state = ns
	var screen: NightScreen = (load("res://scenes/night/night_screen.tscn") as PackedScene).instantiate()
	root.add_child(screen)
	await process_frame
	screen._enter_night_end()
	await _shot("02_night_end_run_saved", 20)
	screen.queue_free()
	await process_frame
	# Day 2: relic pick, "Run saved", Isolde's heart 1 chat, then dawn.
	RunFlow.run.bonds_start[&"knight_commander"] = 22
	RunFlow.next_scene()
	var day: DayScreen = (load("res://scenes/day/day_screen.tscn") as PackedScene).instantiate()
	root.add_child(day)
	await _shot("03a_relic_pick", 30)
	day._pick_relic(0)
	await _shot("03b_run_saved", 10)
	day._start_dawn()
	await _shot("03c_heart_chat", 10)
	day._chat._next()
	await _shot("03d_heart_chat_answer", 10)
	day._chat._next()
	await _shot("03e_heart_scene_page1", 10)
	while day._chat.is_open():
		day._chat._next()
	await _shot("03_dawn", 10)
	day.stage = DayScreen.Stage.EVENT if day.day.event_pending() else DayScreen.Stage.SHOP
	day._refresh()
	await _shot("04_event", 10)
	if day.day.event_pending():
		day._answer_event(0 if day.day.gold_now() >= day.day.event.price else 1)
		await _shot("05_event_result", 10)
		day.stage = DayScreen.Stage.SHOP
		day._refresh()
	day.cursor = 0
	day._press_a(0)   # Treasury
	day.cursor = 2
	day._refresh()
	await _shot("06_castle_tab", 20)
	day._switch_tab()
	day._press_y(0)   # Hang Out with the partner
	day.cursor = 2
	day._press_a(2)   # Hire
	await _shot("07_units_tab", 20)
	day._switch_tab()
	day.cursor = 4
	day._press_a(4)   # Scout
	await _shot("08_scout", 10)
	day.stage = DayScreen.Stage.SHOP
	day._refresh()
	day._pause.visible = true
	await _shot("08b_day_pause_assist", 10)
	day._pause.visible = false
	var opts_scene: String = RunFlow.start_night()
	day.queue_free()
	await process_frame
	var n2: NightScreen = (load(opts_scene) as PackedScene).instantiate()
	root.add_child(n2)
	await _shot("09_night_2_card", 20)
	n2._enter_prep()
	await _shot("10_night_2_prep", 20)
	# Run end (the castle fell) screen.
	n2.queue_free()
	await process_frame
	RunFlow.run.phase = RunState.Phase.OVER
	RunFlow.run.won = false
	var end: DayScreen = (load("res://scenes/day/day_screen.tscn") as PackedScene).instantiate()
	root.add_child(end)
	await _shot("11_run_end", 20)
	end.queue_free()
	await process_frame
	# Gallery from the start menu.
	var menu2: Node = (load("res://scenes/menus/start_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu2)
	var g: Gallery = menu2._gallery
	menu2._menu.visible = false
	g.open()
	await _shot("12_gallery", 20)
	g._show_unit(RunFlow.run.content.unit_by_id(&"knight_commander") if RunFlow.run != null else load("res://data/run1_content.tres").unit_by_id(&"knight_commander"))
	await _shot("13_gallery_isolde", 10)
	quit()
