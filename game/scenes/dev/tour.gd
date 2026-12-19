## Dev tool: walks the whole game and saves a PNG of every screen. Not part of the game.
##   xvfb-run -a godot --path game --resolution 1280x800 --rendering-driver opengl3 -s res://scenes/dev/tour.gd -- out=/tmp/tour
extends SceneTree

var out: String = "/tmp/tour"
var n: int = 0


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _game() -> Node:
	return root.get_node("Game")


func _shot(name: String) -> void:
	await _frames(6)
	await RenderingServer.frame_post_draw
	n += 1
	var p: String = out.path_join("%02d_%s.png" % [n, name])
	root.get_texture().get_image().save_png(p)
	print("saved ", p)


func _frames(k: int) -> void:
	for i: int in k:
		await process_frame


func _scene() -> Node:
	return current_scene


func _goto(path: String) -> void:
	_game().goto(path)
	await _frames(8)


## Plays the rest of the current night headless with the bot.
func _ff_night(g: Node) -> void:
	var ns: NightState = g.night
	while not ns.is_over():
		RunBot.prep(ns)
		var setup: FightSetup = ns.start_fight()
		setup.record_events = false
		ns.finish_fight(CombatSim.new(setup).run())
	_take_gear(g)


## Castle gear: an elite win's offer is taken at once (its first piece goes into the tray).
func _take_gear(g: Node) -> void:
	var run: RunState = g.run
	if not run.gear_offer.is_empty():
		CastleGear.pick(run, run.gear_offer[0])


## Castle gear in prep: two pieces worn, one in the tray, and the unit sheet of a unit that wears one.
func _gear_prep_shot(g: Node) -> void:
	var run: RunState = g.run
	var ns: NightState = g.night
	RunBot.prep(ns)
	run.gear_tray.append_array([&"tower_shield", &"oil_flask", &"longbow"] as Array[StringName])
	var hexes: Array = run.board.keys()
	hexes.sort()
	ns.equip_gear(0, NightState.Zone.BOARD, hexes[0])
	if hexes.size() > 1:
		ns.equip_gear(0, NightState.Zone.BOARD, hexes[hexes.size() - 1])
	var sc: Node = _scene()
	sc.call("refresh")
	(sc.get("_sheet") as UnitSheet).show_unit(run.board[hexes[0]], ns.active_traits())
	await _shot("night4_gear_prep")


func _ff_to_night(g: Node, target: int) -> void:
	var run: RunState = g.run
	while run.night < target and not run.is_over():
		RunBot._day(run)
		g.night = run.start_night()
		_ff_night(g)
		g.night = null
		if run.has_method("end_night"):
			run.call("end_night")
		if run.boon_pending:
			var ch: Array[BoonData] = run.boon_choices()
			run.add_boon(ch[0].id)
			run.boon_pending = false


func _fight_shots(tag: String) -> void:
	var g: Node = _game()
	var sc: Node = _scene()
	RunBot.prep(g.night)
	sc.call("refresh")
	await _shot(tag + "_prep")
	sc.call("_start_fight")
	await _frames(150)
	await _shot(tag + "_fight")
	var guard: int = 0
	Engine.time_scale = 8.0
	while sc.get("_result") == null and guard < 4000:
		await process_frame
		guard += 1
	Engine.time_scale = 1.0
	await _shot(tag + "_result")


func _run() -> void:
	var g: Node = _game()
	g.profile.guided = false   # r3tut: the tour shows the screens without the new player's tips (tutorial_tour.gd has those)
	g.profile.castle_built = true   # r3tut
	g.profile.tutorial_done = true   # r3tut
	g.profile.renown = 120
	await _goto(g.TITLE)
	await _shot("title")
	await _goto(g.NEW_RUN)
	await _shot("new_run")
	# winning seed for the bot, so the tour reaches night 10
	var seed: int = 1
	for s: int in range(1, 40):
		if bool(RunBot.play_run(g.content, s)["won"]):
			seed = s
			break
	g.run = RunState.new(g.content, seed, &"isolde")
	g.night = g.run.start_night()
	await _goto(g.NIGHT)
	await _shot("night0_start")
	await _fight_shots("night0_f1")
	_ff_night(g)
	g.end_night()
	await _frames(10)
	await _shot("day1")
	await _goto(g.CASTLE)
	await _shot("castle_day")
	await _goto(g.DAY)
	(load("res://src/hangout/hangout.gd") as GDScript).call("open")
	await _frames(10)
	await _shot("hangout")
	await _goto(g.DAY)
	_ff_to_night(g, 4)
	await _goto(g.DAY)
	await _shot("day4")
	g.start_night()
	await _frames(10)
	await _gear_prep_shot(g)
	await _fight_shots("night4_f1")
	sc_next()
	await _frames(10)
	await _shot("night4_f2_prep_raw")
	g.run.gear_offer = CastleGear.choices(g.run, 4)
	_scene().call("refresh")
	await _shot("night4_gear_pick")
	var gp: GearPick = _scene().get("_gear_pick")
	if gp != null:
		gp.picked.emit(g.run.gear_offer[0])
	_ff_night(g)
	g.night = null
	# night 5 boss
	RunBot._day(g.run)
	g.start_night()
	await _frames(10)
	var ns: NightState = g.night
	while ns.fight < ns.fights():
		RunBot.prep(ns)
		var setup: FightSetup = ns.start_fight()
		setup.record_events = false
		ns.finish_fight(CombatSim.new(setup).run())
	await _goto(g.NIGHT)
	await _fight_shots("night5_boss")
	g.night = null
	if g.run.has_method("end_night"):
		g.run.call("end_night")
	if g.run.boon_pending:
		await _goto(g.BOON)
		await _shot("boon_pick")
		run_add_first_boon(g)
	_ff_to_night(g, 9)
	await _goto(g.DAY)
	await _shot("day9")
	g.open_pause()
	await _frames(6)
	await _shot("pause")
	g.close_pause()
	_ff_to_night(g, 11)
	await _goto(g.RUN_END)
	await _shot("run_end")
	await _goto(g.CASTLE)
	await _shot("castle_between_runs")
	await _goto(g.TITLE)
	await _shot("title_after")
	quit()


func sc_next() -> void:
	var sc: Node = _scene()
	if sc.has_method("_next"):
		sc.call("_next")


func run_add_first_boon(g: Node) -> void:
	var ch: Array[BoonData] = g.run.boon_choices()
	g.run.add_boon(ch[0].id)
	g.run.boon_pending = false
