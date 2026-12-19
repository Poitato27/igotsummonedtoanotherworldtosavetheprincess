extends GutTest
## The GDD section 13 balance tests, played by the bots with 1 run each: each must run and give a number.
## Balance isn't tuned yet, so the bands are only reported here. Thousands of runs, with each band:
## tools/balance/balance.sh.

const RUNS: int = 1


func _check(id: StringName) -> void:
	var row: Dictionary = Balance.run_test(id, RUNS)
	assert_false(row.is_empty(), "%s ran" % id)
	assert_true(is_finite(float(row["value"])), "%s gave a number" % id)
	assert_true(float(row["lo"]) <= float(row["hi"]), "%s has a band" % id)
	gut.p("BALANCE %s: %s [band %s to %s]" % [row["name"], row["text"], row["lo"], row["hi"]])


func test_every_gdd_test_is_here() -> void:
	assert_eq(Balance.TESTS.size(), 21, "GDD section 13 lists 16 balance tests and 5 gear tests")


func test_base_game() -> void:
	_check(&"base_game")


func test_full_castle() -> void:
	_check(&"full_castle")


func test_hardest() -> void:
	_check(&"hardest")


func test_simple_bot() -> void:
	_check(&"simple_bot")


func test_gold_split() -> void:
	_check(&"gold_split")


func test_no_solved_opening() -> void:
	_check(&"no_solved_opening")


func test_fight_wins() -> void:
	_check(&"fight_wins")


func test_boss_nights() -> void:
	_check(&"boss_nights")


func test_full_stack() -> void:
	_check(&"full_stack")


func test_keep_timing() -> void:
	_check(&"keep_timing")


func test_every_buy_used() -> void:
	_check(&"every_buy_used")


func test_camp_orders() -> void:
	_check(&"camp_orders")


func test_barracks_guard() -> void:
	_check(&"barracks_guard")


func test_heroines() -> void:
	_check(&"heroines")


func test_run_length() -> void:
	_check(&"run_length")


func test_bond() -> void:
	_check(&"bond")


func test_good_and_greedy_bots_play_whole_runs() -> void:
	for style: RunBot.Style in [RunBot.Style.GOOD, RunBot.Style.GREEDY]:
		var r: Dictionary = RunBot.play(Balance.content(), 4242, {"style": style, "levels": Balance.full_castle_levels(), "castle_level": 4})
		assert_true(bool(r["over"]), "style %d finished the run" % style)
		assert_gt(int(r["gold"]["buys"]), 0, "style %d used building buys" % style)
	var greedy: Dictionary = RunBot.play(Balance.content(), 4243, {"style": RunBot.Style.GREEDY})
	assert_true(greedy["bought"].has(&"savings") or greedy["bought"].has(&"interest"), "the greedy bot goes Bank first")


func test_gear_wins() -> void:
	_check(&"gear_wins")


func test_gear_pieces() -> void:
	_check(&"gear_pieces")


func test_gear_use() -> void:
	_check(&"gear_use")


func test_gear_full_stack() -> void:
	_check(&"gear_full_stack")


func test_gear_gap() -> void:
	_check(&"gear_gap")
