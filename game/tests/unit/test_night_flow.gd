extends GutTest
## The night screen's fight flow (review round 1): skip and speed, the result band that leaves the board
## in view and goes on by itself, the boss card, bar and plate, the Final stand, what's at stake, the
## night's waves on the banner pips, and no shop keys under a result.

const NIGHT := "res://scenes/night.tscn"

var _runs_played: int = 0


func before_each() -> void:
	Game.run = null
	Game.night = null
	Game.fight_speed = 1.0
	_runs_played = Game.profile.runs_played


func after_each() -> void:
	Game.profile.runs_played = _runs_played
	Game.fight_speed = 1.0
	get_tree().paused = false


func after_all() -> void:
	Game.run = null
	Game.night = null


func _run(seed: int, night_no: int, fight: int = 1) -> RunState:
	var run := RunState.new(Game.content, seed, &"isolde")
	run.skip_first_night()
	run.night = night_no
	run.castle_health = 60
	run.board[Hex.index(Vector2i(3, 4))] = OwnedUnit.new(Game.content.units_of_cost(1)[0], 1, 1)
	Game.run = run
	Game.night = run.start_night()
	Game.night.fight = fight
	return run


func _scene() -> Node:
	var scene: Node = (load(NIGHT) as PackedScene).instantiate()
	add_child_autofree(scene)
	await wait_process_frames(3)
	return scene


func _result(won: bool, threat: int = 1) -> FightResult:
	var r := FightResult.new()
	r.outcome = FightResult.Outcome.WIN if won else FightResult.Outcome.LOSS_WIPED
	r.threat_alive = 0 if won else threat
	return r


func _texts(n: Node) -> String:
	var out: PackedStringArray = []
	for c: Node in n.find_children("*", "", true, false):
		if c is Label:
			out.append((c as Label).text)
		elif c is Ribbon:
			out.append((c as Ribbon).text)
	return "\n".join(out)


# ---------------------------------------------------------------- words

func test_night_kinds_in_plain_words() -> void:
	var run := RunState.new(Game.content, 1, &"isolde")
	assert_eq(run.night_kind_text(0), "the first night")
	assert_eq(run.night_kind_text(1), "an easy night")
	assert_eq(run.night_kind_text(2), "", "a plain night has no word")
	assert_eq(run.night_kind_text(3), "a hard night")
	assert_eq(run.night_kind_text(5), "the boss night")
	assert_eq(run.night_kind_text(10), "the last night")


func test_banner_line_has_no_dev_labels() -> void:
	var run := _run(3, 2)
	var script: GDScript = load("res://scenes/night.gd")
	assert_eq(script.call("banner_line", Game.night), "Fight 1 of 5", "a plain night: no word")
	run.night = 1
	assert_eq(script.call("banner_line", Game.night), "Fight 1 of 5 on an easy night")
	run.night = 3
	assert_eq(script.call("banner_line", Game.night), "Fight 1 of 5 on a hard night")


func test_plate_always_shows_the_castle_stake() -> void:
	_run(5, 4)
	var scene: Node = await _scene()
	var plate: CastlePlate = scene.get("_plate")
	assert_eq(plate.stake_line, "Lose: up to %d castle damage" % Game.night.at_stake())
	assert_string_contains(plate.gold_line, "Win +%d gold" % Game.night.gold_if_win())


# ---------------------------------------------------------------- the night's waves on the pips

func test_wave_for_matches_the_ghosts() -> void:
	var run := _run(8, 4)
	for f: int in range(1, 6):
		Game.night.fight = f
		var a: Array[UnitPlacement] = Game.night.wave_for(f)
		var b: Array[UnitPlacement] = Game.night.ghost_wave()
		assert_eq(a.size(), b.size(), "fight %d" % f)
		for i: int in a.size():
			assert_eq(a[i].data, b[i].data)
			assert_eq(a[i].hex, b[i].hex)
	assert_eq(run.night, 4)


func test_each_pip_tells_its_wave() -> void:
	_run(8, 5)
	var scene: Node = await _scene()
	var banner: NightBanner = scene.get("_banner")
	assert_eq(banner.pip_tips.size(), 5)
	assert_string_contains(banner.pip_tips[0], "Fight 1: %d enemies" % Game.night.wave_for(1).size())
	assert_string_contains(banner.pip_tips[4], Game.run.boss_for(5).full_name, "the boss pip names the boss")
	var at: Vector2 = banner.pip_rect(2).get_center()
	assert_eq(banner.pip_at(at), 2)
	assert_eq(banner.call("_get_tooltip", at), banner.pip_tips[2])
	assert_false(banner.call("_has_point", Vector2(600, 120)), "the rest of the banner lets the board have the mouse")


# ---------------------------------------------------------------- result band

func test_result_band_leaves_the_board_in_view() -> void:
	_run(9, 1)
	var scene: Node = await _scene()
	scene.call("_start_fight")
	scene.call("_on_fight_finished", _result(true))
	await wait_process_frames(2)
	var band: FightResultBand = scene.get("_result")
	assert_not_null(band)
	var board: BoardView = scene.get("board")
	assert_gt(band.panel.get_global_rect().position.y, board.bench_to_screen(0).y, "the band sits below the bench, over the shelf")
	assert_eq(get_viewport().gui_get_focus_owner(), band.next_button, "Next has focus")
	assert_eq(board.mode, BoardView.Mode.FIGHT, "the board still shows who is left standing")


func test_result_goes_on_by_itself() -> void:
	_run(9, 1)
	var scene: Node = await _scene()
	scene.call("_start_fight")
	scene.call("_on_fight_finished", _result(false, 2))
	var band: FightResultBand = scene.get("_result")
	assert_eq(band.auto_seconds, 3.5, "a loss stays up for 3.5 s")
	band.call("_process", 3.6)
	assert_null(scene.get("_result"), "and then the next prep comes")
	assert_eq(Game.night.fight, 2)


func test_result_waits_when_held() -> void:
	_run(9, 1)
	var scene: Node = await _scene()
	scene.call("_start_fight")
	scene.call("_on_fight_finished", _result(true))
	var band: FightResultBand = scene.get("_result")
	assert_eq(band.auto_seconds, 2.0)
	band.tally_button.grab_focus()
	band.call("_process", 0.1)
	band.call("_process", 3.0)
	assert_not_null(scene.get("_result"), "moving off Next holds it")


func test_end_of_night_waits_for_a_press() -> void:
	_run(9, 1, 5)
	var scene: Node = await _scene()
	scene.call("_start_fight")
	scene.call("_on_fight_finished", _result(true))
	var band: FightResultBand = scene.get("_result")
	assert_eq(band.auto_seconds, 0.0)


func test_shop_keys_do_nothing_under_a_result() -> void:
	var run := _run(9, 1)
	run.gold = 30
	var scene: Node = await _scene()
	scene.call("_start_fight")
	scene.call("_on_fight_finished", _result(true))
	var gold: int = run.gold
	var locked: bool = Game.night.locked
	var ev := InputEventAction.new()
	ev.action = &"reroll"
	ev.pressed = true
	scene.call("_unhandled_input", ev)
	var ev2 := InputEventAction.new()
	ev2.action = &"lock_shop"
	ev2.pressed = true
	scene.call("_unhandled_input", ev2)
	scene.call("_do_reroll")
	scene.call("_do_lock")
	assert_eq(run.gold, gold, "no reroll")
	assert_eq(Game.night.locked, locked, "no lock")
	assert_true((scene.get("_reroll") as IronButton).disabled)


# ---------------------------------------------------------------- speed and skip

func test_speed_offers_x4_and_follows_the_pause_menu() -> void:
	assert_true(load("res://scenes/night.gd").SPEEDS.has(4.0))
	_run(9, 1)
	var scene: Node = await _scene()
	scene.call("_start_fight")
	Game.fight_speed = 4.0   # changed in the pause menu
	scene.call("restore_focus")
	var board: BoardView = scene.get("board")
	assert_eq(board.speed, 4.0)
	assert_eq((scene.get("_speed") as IronButton).text, "Speed x4")


func test_skip_only_from_run_two() -> void:
	_run(9, 1)
	Game.profile.runs_played = 0
	var scene: Node = await _scene()
	scene.call("_start_fight")
	assert_false((scene.get("_skip") as IronButton).visible, "no skip in the first run")
	scene.call("_do_skip")
	assert_true(scene.get("_fighting"))


func test_skip_jumps_to_the_result() -> void:
	_run(9, 1)
	Game.profile.runs_played = 1
	var scene: Node = await _scene()
	scene.call("_start_fight")
	assert_true((scene.get("_skip") as IronButton).visible)
	scene.call("_do_skip")
	assert_false(scene.get("_fighting"))
	assert_not_null(scene.get("_result"), "the result is up")


# ---------------------------------------------------------------- bosses

func test_boss_lines_have_every_boss() -> void:
	for id: StringName in [&"brannoc", &"vex", &"malgrave"]:
		var b := UnitData.new()
		b.id = id
		assert_ne(BossLines.rule(b), "", "%s rule" % id)
		assert_ne(BossLines.answer(b), "", "%s answer" % id)
		assert_ne(BossLines.loss(b), "", "%s loss" % id)
		assert_ne(BossLines.malgrave(b, false), "", "%s Malgrave line" % id)
	assert_ne(BossLines.malgrave(null, true), "", "the Final stand line")


func test_boss_card_bar_and_plate() -> void:
	var run := _run(9, 5, 5)
	var scene: Node = await _scene()
	var card: BossCard = scene.get("_boss_card")
	assert_not_null(card, "the boss card is up in the boss prep")
	assert_eq(card.boss_name, run.boss_for(5).full_name)
	assert_eq(get_viewport().gui_get_focus_owner(), card.close_button)
	card.close()
	await wait_process_frames(2)
	assert_null(scene.get("_boss_card"))
	scene.call("refresh")
	assert_null(scene.get("_boss_card"), "it shows once")
	scene.call("_start_fight")
	var bar: BossBar = scene.get("_boss_bar")
	assert_true(bar.visible, "a boss bar in the fight")
	assert_eq(bar.boss_name, run.boss_for(5).full_name)
	var marked: int = 0
	var board: BoardView = scene.get("board")
	for n: Node in board.units_layer.get_children():
		if n is BoardUnit and (n as BoardUnit).get_node_or_null("BossPlate") != null:
			marked += 1
			assert_almost_eq((n as BoardUnit).size_factor(), BoardUnit.BOSS_SCALE, 0.001, "drawn bigger by BoardUnit")
	assert_eq(marked, 1, "the boss stands out")
	scene.call("_on_fight_finished", _result(false, 4))
	var band: FightResultBand = scene.get("_result")
	assert_eq(band.why, BossLines.loss(run.boss_for(5)), "a boss loss names the boss's rule")


func test_final_stand_is_shown() -> void:
	var run := _run(9, 10, 5)
	var scene: Node = await _scene()
	(scene.get("_boss_card") as BossCard).close()
	await wait_process_frames(1)
	scene.call("_start_fight")
	scene.call("_on_fight_finished", _result(false, 4))
	var band: FightResultBand = scene.get("_result")
	assert_eq(band.title, "Final stand")
	assert_string_contains(band.why, "one last fight")
	assert_string_contains(band.why, "10 more gold")
	assert_eq(band.auto_seconds, 0.0, "the Final stand waits for a press")
	assert_false(run.is_over())
	scene.call("_next")
	await wait_process_frames(2)
	var banner: NightBanner = scene.get("_banner")
	assert_string_contains(banner.line, "Final stand")
	var card: BossCard = scene.get("_boss_card")
	assert_not_null(card, "the boss card comes back for the Final stand")
	assert_eq(card.kicker, "The Final stand")


# ---------------------------------------------------------------- bench

func test_bench_full_hint() -> void:
	var run := _run(9, 1)
	var scene: Node = await _scene()
	var hint: Label = scene.get("_bench_hint")
	assert_false(hint.visible)
	for i: int in run.bench.size():
		run.bench[i] = OwnedUnit.new(Game.content.units_of_cost(1)[1], 1, 1)
	scene.call("refresh")
	assert_true(hint.visible)
	assert_string_contains(hint.text, "Drag a unit onto the shop to sell it")
