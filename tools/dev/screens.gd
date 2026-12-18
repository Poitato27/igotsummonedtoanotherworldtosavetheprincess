## Takes the README screenshots of the playable build (needs a real renderer, not --headless):
##   xvfb-run -a -s "-screen 0 1280x800x24" godot --path . --rendering-driver opengl3 --resolution 1280x800 -s tools/dev/screens.gd -- out=docs/playable/img
## Plays the tutorial night by script and saves a picture at each interesting moment.
extends SceneTree

var out: String = "docs/playable/img"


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


func _run() -> void:
	NightScreen.saving = false
	# Start menu
	var menu: Node = (load("res://scenes/menus/start_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _shot("01_start_menu", 20)
	menu.queue_free()
	await process_frame
	# Tutorial night
	NightScreen.pending_options = Tutorial.options()
	var ns: NightScreen = (load("res://scenes/night/night_screen.tscn") as PackedScene).instantiate()
	root.add_child(ns)
	await _shot("02_night_card", 20)
	ns._enter_prep()
	await _shot("03_tutorial_welcome", 30)
	ns._tutor_next()
	await _shot("04_tutorial_partner", 10)
	ns._tutor_next()
	ns.prep.point_at_shop(0)
	ns.prep.confirm()
	ns.prep.point_at_shop(1)
	ns.prep.confirm()
	await _shot("05_tutorial_bought", 20)
	ns._tutor_next()
	ns.prep.point_at_shop(2)
	ns.prep.confirm()
	ns._tutor_next()
	ns.prep.point_at_hex(Hex.index(Vector2i(3, 5)))
	await _shot("06_prep_board", 20)
	ns.show_trait_tip(10.0)
	await _shot("06b_trait_panel", 6)
	ns._trait_tip.visible = false
	ns._start_fight()
	await _shot("07_fight_start", 30)
	await _shot("08_fight_mid", 70)
	while ns.mode == NightScreen.Mode.FIGHT:
		await process_frame
	await _shot("09_result", 5)
	ns._after_result()
	await _shot("10_tutorial_after_fight", 20)
	ns._tutor_next()
	ns.prep.point_at_shop(0)
	ns.prep.confirm()
	await _shot("11_combined_2star", 20)
	ns._tutor_next()
	await _shot("12_tutorial_bench", 20)
	ns._pause.visible = false
	ns._open_pause()
	await _shot("13_pause", 10)
	ns._pause.visible = false
	ns._settings_menu.visible = true
	ns._settings_menu.redraw()
	await _shot("14_settings", 10)
	quit()
