## Screenshots of the board demo (prep, then a fight). Not part of the game.
##   xvfb-run -a godot --path game --rendering-driver opengl3 -s ../tools/build/board_shots.gd -- out=/tmp/shots
extends SceneTree

var out: String = "/tmp/board_shots"


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(out.path_join(name + ".png"))
	print("saved ", out.path_join(name + ".png"))


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _run() -> void:
	root.size = Vector2i(1600, 900)
	var demo: BoardDemo = (load("res://src/board/board_demo.tscn") as PackedScene).instantiate()
	root.add_child(demo)
	await _frames(10)
	var bv: BoardView = demo.board_view
	# Hover a unit to show its name.
	var ev := InputEventMouseMotion.new()
	ev.position = bv.hex_to_screen(Hex.index(Vector2i(3, 6))) + Vector2(0, -40)
	bv._gui_input(ev)
	await _frames(5)
	await _shot("01_prep")
	demo._fight()
	var waits: Array[int] = [40, 90, 120, 150]
	for i: int in waits.size():
		await _frames(waits[i])
		print("tick ", bv._sim.tick, " over ", bv._sim.is_over())
		await _shot("%02d_fight" % (i + 2))
	quit()
