## Gear on the night screen (GDD section 5, "Gear"): the chest at the bench's left end, picking a piece and
## then a unit, the Gear row and the held preview on the unit sheet, the ghost elite's badge and sheet,
## "Who gets it?" after the elite win, the tally's gear line, the sell area's note and the pad's stops.
extends GutTest

const NIGHT := "res://scenes/night.tscn"


func before_each() -> void:
	Game.run = null
	Game.night = null


func after_all() -> void:
	Game.run = null
	Game.night = null


func _run(armory: bool = true) -> RunState:
	var run := RunState.new(Game.content, 9, &"isolde")
	if armory:
		run.use_castle({&"keep": 1, &"barracks": 1, &"bank": 1, &"training_field": 1, &"armory": 1}, 2)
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


func test_no_armory_no_chest() -> void:
	_run(false)
	var scene: Node = await _open()
	assert_false((scene.get("_chest") as GearChest).visible)


func test_the_chest_sits_left_of_the_bench() -> void:
	_run()
	var scene: Node = await _open()
	var chest: GearChest = scene.get("_chest")
	assert_true(chest.visible, "on with the Armory, even when empty")
	var board: BoardView = scene.get("board")
	assert_lt(chest.get_global_rect().end.x, board.bench_to_screen(0).x, "left of the first bench slot")


func test_a_chest_piece_then_a_unit_puts_it_on() -> void:
	var run := _run()
	run.gear_chest = [CastleGear.piece(&"brute_chain", 1), CastleGear.piece(&"grapple", 3)] as Array[Dictionary]
	var scene: Node = await _open()
	var chest: GearChest = scene.get("_chest")
	assert_eq(chest.items.size(), 2)
	var h: int = Hex.index(Vector2i(3, 4))
	scene.call("_on_chest_token", 0)
	var board: BoardView = scene.get("board")
	assert_true(board.gear_pick, "the board waits for a unit")
	assert_true((scene.get("_gear_hint") as Label).visible)
	board.unit_picked.emit(NightState.Zone.BOARD, h)
	assert_eq((run.board[h] as OwnedUnit).gear, &"brute_chain")
	assert_false(board.gear_pick)
	await wait_process_frames(1)
	assert_eq(chest.items.size(), 1, "the chest shows only spare pieces")


func test_the_sheet_shows_the_gear_row_with_its_origin_and_the_held_preview() -> void:
	var run := _run()
	var h: int = Hex.index(Vector2i(3, 4))
	(run.board[h] as OwnedUnit).gear = &"brute_chain"
	(run.board[h] as OwnedUnit).gear_night = 3
	var scene: Node = await _open()
	var sheet: UnitSheet = scene.get("_sheet")
	sheet.show_unit(run.board[h])
	var row: Node = sheet.find_child("GearRow", true, false)
	assert_not_null(row)
	var text: RichTextLabel = row.get_child(1).get_child(1)
	assert_string_contains(text.text, "Brute's chain")
	assert_string_contains(text.text, GearSet.find(&"brute_chain").text)
	assert_eq((sheet.find_child("Origin", true, false) as Label).text, "Taken from a Brute elite, night 3.")
	assert_not_null(sheet.find_child("Move", true, false), "Move it, in prep")
	sheet.show_unit(run.board[h], [], GearSet.find(&"hooked_axe"))
	var held: Label = sheet.find_child("HeldRow", true, false)
	assert_string_contains(held.text, "no stun → a 1.5-second stun")
	assert_string_contains(held.text, "Swaps with the Brute's chain.")


func test_the_ghost_elite_wears_his_piece_and_his_sheet_says_win_to_take_it() -> void:
	var run := _run()
	Game.night.fight = 5
	var scene: Node = await _open()
	var g: GearData = CastleGear.elite_piece(run, 1)
	var elite: UnitPlacement = null
	for p: UnitPlacement in Game.night.ghost_wave():
		if p.rule_x == 2:
			elite = p
	assert_eq(elite.gear, g.id)
	var sheet: UnitSheet = scene.get("_sheet")
	sheet.show_unit(elite)
	assert_eq((sheet.find_child("Origin", true, false) as Label).text, "Win this fight to take it.")
	assert_string_contains((scene.get("_plate") as CastlePlate).gold_line, "and the %s" % CastleGear.short_name(g))


func test_the_elite_win_opens_who_gets_it_before_the_night_ends() -> void:
	var run := _run()
	Game.night.fight = Game.night.fights()
	var scene: Node = await _open()
	scene.call("_start_fight")
	scene.call("_on_fight_finished", _win())
	assert_false(run.gear_pending.is_empty())
	scene.call("_next")
	var who: GearWho = scene.get("_who")
	assert_not_null(who, "Who gets it? comes before the day")
	assert_false((scene.get("_sheet") as Control).visible, "in the right panel")
	var board: BoardView = scene.get("board")
	assert_true(board.gear_pick)
	assert_eq(board.mode, BoardView.Mode.PREP, "your units in view")
	assert_eq(who.second_button().text, "Put it in the chest")
	var h: int = Hex.index(Vector2i(3, 4))
	var o: OwnedUnit = run.board[h]
	var g: GearData = who.gear
	assert_eq(board.gear_rings.has(o), CastleGear.suits(g, o.data), "a ring on the units it suits")
	# Picking the unit gives it to her (the day would come next; not in a test scene).
	scene.set("_who_then", Callable())
	board.unit_picked.emit(NightState.Zone.BOARD, h)
	assert_eq(o.gear, g.id)
	assert_true(run.gear_pending.is_empty())
	assert_null(scene.get("_who"))


func test_with_a_full_chest_the_second_choice_melts_it() -> void:
	var run := _run()
	for id: StringName in [&"grapple", &"rune_staff", &"war_horn"]:
		run.gear_chest.append(CastleGear.piece(id, 1))
	run.gear_pending = CastleGear.piece(&"dark_cloak", 1)
	var scene: Node = await _open()
	var who: GearWho = scene.get("_who")
	assert_not_null(who, "a waiting piece opens Who gets it? in prep")
	assert_eq(who.second_button().text, "Melt it down: +%d gold" % CastleGear.MELT_GOLD)
	var gold: int = run.gold
	who.second_button().pressed.emit()
	assert_eq(run.gold, gold + CastleGear.MELT_GOLD)
	assert_null(scene.get("_who"))


func test_the_tally_shows_a_gear_line() -> void:
	var run := _run()
	(run.board[Hex.index(Vector2i(3, 4))] as OwnedUnit).gear = &"grapple"
	var scene: Node = await _open()
	scene.call("_start_fight")
	var sim: CombatSim = scene.get("_sim")
	(scene.get("_sheet") as UnitSheet).show_tally(sim)
	var line: Label = (scene.get("_sheet") as UnitSheet).find_child("GearLine", true, false)
	assert_not_null(line)
	assert_true(line.visible)
	assert_eq(line.text, "Ambusher's grapple: jumped her next to their back row")


func test_the_sell_area_says_where_her_gear_goes() -> void:
	var o := OwnedUnit.new(Game.content.unit_by_id(&"hilde"), 1, 1)
	assert_eq(BoardView.sell_gear_note(o, false), "")
	o.gear = &"grapple"
	assert_eq(BoardView.sell_gear_note(o, false), "Her gear goes to the chest.")
	assert_eq(BoardView.sell_gear_note(o, true), "Her gear melts down for 3 gold.")


func test_l1_r1_step_through_shop_bench_board_and_chest() -> void:
	var run := _run()
	run.gear_chest = [CastleGear.piece(&"grapple", 1)] as Array[Dictionary]
	var scene: Node = await _open()
	var board: BoardView = scene.get("board")
	var chest: GearChest = scene.get("_chest")
	scene.call("restore_focus")
	var r1 := InputEventAction.new()
	r1.action = &"zone_next"
	r1.pressed = true
	scene.call("_input", r1)
	assert_null(get_viewport().gui_get_focus_owner())
	assert_eq(board._cursor_zone, BoardView.ZONE_BENCH, "bench")
	scene.call("_input", r1)
	assert_eq(board._cursor_zone, BoardView.ZONE_BOARD, "board")
	scene.call("_input", r1)
	assert_eq(get_viewport().gui_get_focus_owner(), chest.first_token(), "the chest is the fourth stop")
	scene.call("_input", r1)
	assert_true(get_viewport().gui_get_focus_owner() is Control and not chest.has_token(get_viewport().gui_get_focus_owner()), "back to the shop")


func _win() -> FightResult:
	var r := FightResult.new()
	r.outcome = FightResult.Outcome.WIN
	return r
