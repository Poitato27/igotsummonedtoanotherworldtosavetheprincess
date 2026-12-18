## Dev: plays a run through the real screens (buys, places units, fights) and saves screenshots.
## xvfb-run -a godot --path game --rendering-driver opengl3 -s res://scenes/dev/playthrough.gd -- <out dir> [nights after night 0]
extends SceneTree

var out: String


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "/tmp"
	var nights: int = int(args[1]) if args.size() > 1 else 1
	_play(nights)


func _shot(name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("shot ", name)


func _wait(n: int) -> void:
	for i: int in n:
		await process_frame


func _play(nights: int) -> void:
	var game: Node = root.get_node("Game")
	game.call("goto", "res://scenes/title.tscn")
	await _wait(10)
	await _shot("p01_title")
	game.call("goto", "res://scenes/new_run.tscn")
	await _wait(10)
	await _shot("p02_newrun")
	# A run opens on night 0 (the first night, 3 fights), then a day before every night.
	game.call("new_run", &"isolde", RunState.NORMAL)
	await _wait(10)
	for n: int in nights + 1:
		if n > 0:
			await _shot("p03_day_%d" % n)
			game.call("start_night")
			await _wait(10)
		var scene: Node = current_scene
		var night: NightState = game.get("night")
		for f: int in night.fights():
			# buy what we can afford, then fill the board from the bench
			for i: int in 5:
				if night.shop[i] != null and night.shop[i].cost <= night.run.gold:
					night.buy(i)
			var free_hexes: Array[int] = []
			for h: int in Hex.COUNT:
				if Hex.is_player_side(h) and not night.run.board.has(h):
					free_hexes.append(h)
			for b: int in night.run.bench.size():
				if night.run.bench[b] != null and night.on_board_count() < night.run.team_size() and not free_hexes.is_empty():
					night.move(NightState.Zone.BENCH, b, NightState.Zone.BOARD, free_hexes.pop_back())
			await _wait(5)
			if n == 0:
				await _shot("p04_prep_n0_f%d" % (f + 1))
			game.set("fight_speed", 2.0 if n == 0 else 50.0)
			scene.get("board").call("set_speed", game.get("fight_speed"))
			scene.call("_start_fight")
			scene.get("board").call("set_speed", game.get("fight_speed"))
			await _wait(90)
			if n == 0:
				await _shot("p05_fight_n0_f%d" % (f + 1))
			var guard: int = 0
			while scene.get("_result") == null and guard < 3000:
				await process_frame
				guard += 1
			await _wait(5)
			if f == 0 and n == 0:
				await _shot("p06_result")
			scene.call("_next")
			await _wait(5)
			if game.get("night") == null:
				break
		await _wait(10)
		if current_scene != null and current_scene.scene_file_path.ends_with("run_end.tscn"):
			await _shot("p07_runend")
			break
	print("played; scene: ", current_scene.scene_file_path if current_scene else "none")
	quit()
