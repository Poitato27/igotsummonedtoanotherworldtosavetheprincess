extends GutTest
## Every screen loads without errors and puts focus on one of its controls (controller first).

const SCREENS: Array[String] = [
	"res://scenes/title.tscn",
	"res://scenes/new_run.tscn",
	"res://scenes/day.tscn",
	"res://scenes/night.tscn",
	"res://scenes/run_end.tscn",
	"res://scenes/pause_menu.tscn",
]


func before_each() -> void:
	Game.run = null
	Game.night = null


func after_all() -> void:
	Game.run = null
	Game.night = null
	get_tree().paused = false


func _focus_in(scene: Node) -> Control:
	var f: Control = get_viewport().gui_get_focus_owner()
	if f != null and scene.is_ancestor_of(f):
		return f
	return null


func _check(path: String) -> Node:
	var packed: PackedScene = load(path)
	assert_not_null(packed, path)
	var scene: Node = packed.instantiate()
	add_child_autofree(scene)
	await wait_process_frames(3)
	assert_not_null(_focus_in(scene), "%s has a focused control" % path)
	return scene


func test_title() -> void:
	await _check(SCREENS[0])


func test_new_run() -> void:
	await _check(SCREENS[1])


func test_day() -> void:
	await _check(SCREENS[2])


func test_night() -> void:
	var scene: Node = await _check(SCREENS[3])
	assert_not_null(scene.get("board"), "night screen has a board")


func test_boon_pick() -> void:
	Game.run = RunState.new(Game.content, 3, &"isolde")
	Game.run.skip_first_night()
	Game.run.boon_pending = true
	var scene: Node = await _check("res://scenes/boon.tscn")
	var cards: int = 0
	for n: Node in scene.find_children("*", "", true, false):
		if n is PeriodButton:
			cards += 1
	assert_eq(cards, 3, "three boons to pick from")
	assert_true(_focus_in(scene) is PeriodButton, "a boon card has focus")


func test_run_end() -> void:
	Game.run = RunState.new(Game.content, 3, &"isolde")
	Game.run.skip_first_night()
	await _check(SCREENS[4])


func test_pause_menu() -> void:
	await _check(SCREENS[5])


func test_title_continue_off_without_a_run() -> void:
	var scene: Node = await _check(SCREENS[0])
	var cont: PaperItem = scene.get("_continue")
	assert_true(cont.disabled)


func test_advisor_tip_comes_from_the_text_file() -> void:
	var run := RunState.new(Game.content, 5, &"maren")
	run.skip_first_night()
	var rng := RandomNumberGenerator.new()
	var tip: String = AdvisorTips.pick(run, rng)
	assert_ne(tip, "", "night 1 has a first_day tip")


func test_night_shop_buy_updates_gold() -> void:
	Game.run = RunState.new(Game.content, 7, &"isolde")
	Game.run.skip_first_night()
	Game.run.gold = 50
	Game.night = Game.run.start_night()
	var scene: Node = await _check(SCREENS[3])
	var before: int = Game.run.gold
	scene.call("_buy", 0)
	assert_lt(Game.run.gold, before)
	var gold_coin: Coin = scene.get("_gold")
	assert_eq(gold_coin.value, str(Game.run.gold))
