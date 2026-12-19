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


## Gear: a piece won headless goes to a unit at once (the bot's "Who gets it?").
func _take_gear(g: Node) -> void:
	RunBot._place_pending(g.run)


## Gear in prep: two pieces worn, one in the chest, and the unit sheet of a unit that wears one.
func _gear_prep_shot(g: Node) -> void:
	var run: RunState = g.run
	var ns: NightState = g.night
	RunBot.prep(ns)
	for id: StringName in [&"brute_chain", &"dark_cloak", &"rune_staff"]:
		if run.gear_chest.size() < CastleGear.CHEST_SLOTS:
			run.gear_chest.append(CastleGear.piece(id, 3))
	RunBot.place_gear(ns)
	var hexes: Array = run.board.keys()
	hexes.sort()
	for h: int in hexes:
		var o: OwnedUnit = run.board[h]
		if o.gear != &"" and run.gear_chest.is_empty():
			ns.unequip_gear(NightState.Zone.BOARD, h)
	var sc: Node = _scene()
	sc.call("refresh")
	for h: int in hexes:
		if (run.board[h] as OwnedUnit).gear != &"":
			(sc.get("_sheet") as UnitSheet).show_unit(run.board[h], ns.active_traits())
			break
	await _shot("night4_gear_prep")


## Night 4's elite fight (a carrier night): his sheet in prep, the fight, then "Who gets it?".
func _carrier_shots(g: Node) -> void:
	var ns: NightState = g.night
	while ns.fight < ns.fights() and not ns.is_over():
		RunBot.prep(ns)
		var setup: FightSetup = ns.start_fight()
		setup.record_events = false
		ns.finish_fight(CombatSim.new(setup).run())
	var sc: Node = _scene()
	RunBot.prep(ns)
	sc.call("refresh")
	for p: UnitPlacement in ns.ghost_wave():
		if p.gear != &"":
			(sc.get("_sheet") as UnitSheet).show_unit(p)
	await _shot("night4_carrier_prep")
	sc.call("_start_fight")
	await _frames(150)
	await _shot("night4_carrier_fight")
	var guard: int = 0
	Engine.time_scale = 8.0
	while sc.get("_result") == null and guard < 4000:
		await process_frame
		guard += 1
	Engine.time_scale = 1.0
	await _shot("night4_carrier_result")
	if g.run.gear_pending.is_empty():
		g.run.gear_pending = CastleGear.piece(CastleGear.elite_piece(g.run, 4).id, 4)   # lost: shown anyway
	sc_next()
	await _frames(10)
	var board: BoardView = sc.get("board")
	var who: GearWho = sc.get("_who")
	if who != null:
		var first: int = -1
		for h: Variant in g.run.board:
			if board.gear_rings.has(g.run.board[h]) or first < 0:
				first = int(h)
		who.show_preview(sc.call("_who_preview", g.run.board[first]))
		await _shot("night4_who_gets_it")
		board.unit_picked.emit(NightState.Zone.BOARD, first)
		await _frames(10)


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
	g.run.gear_mode = CastleGear.FORCED_ON   # gear in the tour (the test switch), so its screens show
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
	_ff_to_night(g, 2)
	# the small boon pick after night 2
	RunBot._day(g.run)
	g.night = g.run.start_night()
	_ff_night(g)
	g.night = null
	if g.run.boon_pending:
		await _goto(g.BOON)
		await _shot("boon_pick_small")
		run_add_first_boon(g)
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
	await _carrier_shots(g)
	if g.night != null and not (g.night as NightState).is_over():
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
	if not g.run.is_over():
		g.run.boon_pending = true   # the bot may lose the boss fight: show the boss pick anyway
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
	await _plate_shots(g)
	quit()


## Talk plates: other advisors on the wall (a sad and a surprised dawn), Start a run with another heroine,
## and heart scenes with their faces.
func _plate_shots(g: Node) -> void:
	var r := RunState.new(g.content, 3, &"greta")
	r.skip_first_night()
	r.night_log = [{"castle_start": 60, "castle_end": 44, "losses": 2}]
	g.run = r
	await _goto(g.DAY)
	await _shot("day_advisor_greta")
	g.run = RunState.new(g.content, 3, &"wren")
	g.run.skip_first_night()
	g.run.castle_health = 4
	await _goto(g.DAY)
	await _shot("day_advisor_wren")
	await _goto(g.NEW_RUN)
	_scene().call("pick", &"kes")
	await _frames(4)
	await _shot("new_run_kes")
	await _goto(g.DAY)
	# loaded by path: the story scripts use the Game autoload, which a SceneTree script can't name
	var player: GDScript = load("res://src/hangout/evening_player.gd")
	var story: GDScript = load("res://src/hangout/story_text.gd")
	for who: Array in [[&"sera", 2], [&"greta", 1]]:
		var d: UnitData = g.content.unit_by_id(who[0])
		var p: Control = player.call("play_over", _scene(), d, story.call("heart", who[0], who[1]), "Heart %d with %s" % [who[1], d.short_name])
		await _frames(2)
		# go on to the first beat where her face changes
		var faces: Array = p.get("faces")
		for i: int in mini(faces.size() - 1, 30):
			if faces[i] != &"":
				break
			p.call("advance")
			p.call("advance")
		await _frames(30)
		await _shot("heart_%s" % who[0])
		if is_instance_valid(p):
			p.call("skip")
		await _frames(4)


func sc_next() -> void:
	var sc: Node = _scene()
	if sc.has_method("_next"):
		sc.call("_next")


func run_add_first_boon(g: Node) -> void:
	var ch: Array[BoonData] = g.run.boon_choices()
	g.run.add_boon(ch[0].id)
	g.run.boon_pending = false
