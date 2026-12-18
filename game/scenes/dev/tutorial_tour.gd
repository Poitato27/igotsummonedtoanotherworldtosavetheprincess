## Dev tool: walks a new player's first hour (tutorial run, build tutorial, first day) and saves a PNG of
## every tip. Not part of the game. Run it with a fresh HOME so the profile is new:
##   HOME=$(mktemp -d) xvfb-run -a godot --path game --resolution 1280x800 --rendering-driver opengl3 -s res://scenes/dev/tutorial_tour.gd -- out=/tmp/tut
extends SceneTree

var out: String = "/tmp/tut"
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
	await _frames(8)
	await RenderingServer.frame_post_draw
	n += 1
	var p: String = out.path_join("%02d_%s.png" % [n, name])
	root.get_texture().get_image().save_png(p)
	print("saved ", p)


func _frames(k: int) -> void:
	for i: int in k:
		await process_frame


func _goto(path: String) -> void:
	_game().goto(path)
	await _frames(10)


## Shots of every tip that comes up on this screen, closing each one.
func _tips(tag: String, max_tips: int = 6) -> void:
	for i: int in max_tips:
		await _frames(4)
		if not Tips.showing():
			return
		await _shot("%s_tip" % tag)
		Tips._layer.close()
		await _frames(4)


func _play_fight(g: Node) -> void:
	var ns: NightState = g.night
	RunBot.prep(ns)
	var setup: FightSetup = ns.start_fight()
	setup.record_events = false
	ns.finish_fight(CombatSim.new(setup).run())


func _run() -> void:
	var g: Node = _game()
	await _goto(g.TITLE)
	await _shot("title")
	g.ask_new_run(current_scene)
	await _frames(6)
	await _shot("offer")
	(load("res://src/tutorial/tutorial_flow.gd") as GDScript).call("begin")
	await _frames(12)
	await _tips("f1")
	var ns: NightState = g.night
	ns.buy(0)
	current_scene.call("refresh")
	await _tips("f1_bought")
	for f: int in range(2, 7):
		_play_fight(g)
		await _goto(g.NIGHT)
		await _tips("f%d" % f)
	_play_fight(g)
	g.end_night()
	await _frames(20)
	await _shot("heart1")
	await _goto(g.RUN_END)
	await _shot("run_end")
	await _goto(g.CASTLE)
	await _tips("castle")
	await _shot("castle_bare")
	for id: StringName in Tutorial.BUILD_ORDER:
		current_scene.call("_raise", id)
		await _tips("built_" + String(id))
	await _shot("castle_built")
	g.run = RunState.new(g.content, 77, &"maren")
	g.run.use_castle(Castle.levels(g.profile), g.profile.castle_level)
	g.run.skip_first_night()
	g.night = null
	await _goto(g.DAY)
	await _tips("day1")
	await _shot("day1")
	await _goto(g.CASTLE)
	current_scene.call("_select", &"bank")
	await _tips("castle_day")
	await _shot("castle_day_bank")
	await _goto(g.TITLE)
	current_scene.call("_open_tips")
	await _shot("tips_page")
	quit()
