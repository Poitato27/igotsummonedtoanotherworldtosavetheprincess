## Castle gear on the night screen (R1-RULES-T20): the tray, choosing a token and then a unit, the
## gear line on the unit sheet, and the gear pick after an elite win.
extends GutTest

const NIGHT := "res://scenes/night.tscn"


func before_each() -> void:
	Game.run = null
	Game.night = null


func after_all() -> void:
	Game.run = null
	Game.night = null


func _run() -> RunState:
	var run := RunState.new(Game.content, 9, &"isolde")
	run.skip_first_night()
	run.board.clear()
	var d: UnitData = Game.content.unit_by_id(&"hilde")
	run.board[Hex.index(Vector2i(3, 4))] = OwnedUnit.new(d, 1, d.cost)
	Game.run = run
	Game.night = run.start_night()
	return run


func _open() -> Node:
	var scene: Node = (load(NIGHT) as PackedScene).instantiate()
	add_child_autofree(scene)
	await wait_process_frames(3)
	return scene


func test_no_gear_no_tray() -> void:
	_run()
	var scene: Node = await _open()
	var tray: GearTray = scene.get("_gear_tray")
	assert_false(tray.visible)


func test_tray_token_then_unit_puts_the_gear_on() -> void:
	var run := _run()
	run.gear_tray = [&"tower_shield", &"longbow"] as Array[StringName]
	var scene: Node = await _open()
	var tray: GearTray = scene.get("_gear_tray")
	assert_true(tray.visible)
	assert_eq(tray.items.size(), 2)
	var h: int = Hex.index(Vector2i(3, 4))
	scene.call("_on_gear_token", 0)
	var board: BoardView = scene.get("board")
	assert_true(board.gear_pick, "the board waits for a unit")
	assert_true((scene.get("_gear_hint") as Label).visible)
	board.unit_picked.emit(NightState.Zone.BOARD, h)
	assert_eq((run.board[h] as OwnedUnit).gear, &"tower_shield")
	assert_false(board.gear_pick)
	assert_eq(run.gear_tray, [&"longbow"] as Array[StringName])
	await wait_process_frames(1)
	assert_eq(tray.items.size(), 2, "the tray still shows both: one worn, one free")
	# The worn one, then an empty spot: off again.
	var worn: int = -1
	for i: int in tray.items.size():
		if tray.items[i]["unit"] != null:
			worn = i
	scene.call("_on_gear_token", worn)
	board.unit_picked.emit(-1, -1)
	assert_eq((run.board[h] as OwnedUnit).gear, &"")
	assert_eq(run.gear_tray.size(), 2)


func test_the_unit_sheet_shows_the_gear_and_its_rule() -> void:
	var run := _run()
	var h: int = Hex.index(Vector2i(3, 4))
	(run.board[h] as OwnedUnit).gear = &"oil_flask"
	var scene: Node = await _open()
	var sheet: UnitSheet = scene.get("_sheet")
	sheet.show_unit(run.board[h])
	var row: Node = sheet.find_child("GearRow", true, false)
	assert_not_null(row)
	var text: RichTextLabel = row.get_child(1)
	assert_string_contains(text.text, "Oil Flask")
	assert_string_contains(text.text, GearSet.find(&"oil_flask").text)


func test_a_waiting_gear_offer_shows_in_prep_and_picking_fills_the_tray() -> void:
	var run := _run()
	run.gear_offer = CastleGear.choices(run, 1)
	var want: StringName = run.gear_offer[2]
	var scene: Node = await _open()
	var pick: GearPick = scene.get("_gear_pick")
	assert_not_null(pick)
	await wait_process_frames(2)
	assert_true(pick.is_ancestor_of(get_viewport().gui_get_focus_owner()), "the pick has the focus")
	pick.picked.emit(want)
	assert_null(scene.get("_gear_pick"))
	assert_eq(run.gear_tray, [want] as Array[StringName])
	assert_true((scene.get("_gear_tray") as GearTray).visible)


func test_the_elite_win_opens_the_pick_before_the_night_ends() -> void:
	var run := _run()
	Game.night.fight = Game.night.fights()
	var scene: Node = await _open()
	scene.call("_start_fight")
	var win := FightResult.new()
	win.outcome = FightResult.Outcome.WIN
	scene.call("_on_fight_finished", win)
	assert_eq(run.gear_offer.size(), 3)
	scene.call("_next")
	var pick: GearPick = scene.get("_gear_pick")
	assert_not_null(pick, "the pick comes before the day")
	assert_eq(pick.choices.size(), 3)
	scene.get_node("GearPickLayer").queue_free()


func test_pad_up_from_reroll_reaches_the_tray() -> void:
	var run := _run()
	run.gear_tray = [&"iron_helm"] as Array[StringName]
	var scene: Node = await _open()
	(scene.get("_reroll") as Control).grab_focus()
	var up := InputEventAction.new()
	up.action = &"ui_up"
	up.pressed = true
	scene.call("_input", up)
	var tray: GearTray = scene.get("_gear_tray")
	assert_eq(get_viewport().gui_get_focus_owner(), tray.first_token())
	# Up again, from the tray's top row, goes on to the board's cursor.
	scene.call("_input", up)
	assert_null(get_viewport().gui_get_focus_owner())
