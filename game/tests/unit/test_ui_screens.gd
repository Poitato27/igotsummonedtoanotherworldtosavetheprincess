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


func test_advisor_tip_stays_the_same_all_day() -> void:
	Game.run = RunState.new(Game.content, 11, &"kes")
	Game.run.skip_first_night()
	Game.run.night = 4
	Game.run.gold = 60
	var scene: Node = await _check(SCREENS[2])
	var tip: Label = scene.get("_tip")
	var first: String = tip.text
	assert_ne(first, "")
	for i: int in 6:
		Game.run.gold = 60 - i * 9
		scene.call("refresh")
		assert_eq(tip.text, first, "the tip doesn't change after a buy")
	scene.queue_free()
	await wait_process_frames(1)
	var again: Node = await _check(SCREENS[2])
	assert_eq((again.get("_tip") as Label).text, first, "back from the castle grounds: the same tip")


func test_empty_unit_sheet_shows_the_next_fight() -> void:
	Game.run = RunState.new(Game.content, 7, &"isolde")
	Game.run.skip_first_night()
	Game.night = Game.run.start_night()
	var sheet := UnitSheet.new()
	sheet.config = Game.content.config
	add_child_autofree(sheet)
	await wait_process_frames(1)
	sheet.show_empty()
	var texts: PackedStringArray = []
	for n: Node in sheet.find_children("*", "", true, false):
		if n is Label:
			texts.append((n as Label).text)
		elif n is RichTextLabel:
			texts.append((n as RichTextLabel).get_parsed_text())
	var all: String = "\n".join(texts)
	assert_string_contains(all, "Next fight")
	assert_string_contains(all, "%d enemies" % Game.night.ghost_wave().size())
	assert_string_contains(all, "takes up to %d damage" % Game.night.at_stake())


func test_traits_scroll_shows_seven_traits_inside_the_rods() -> void:
	var list: Array[Dictionary] = []
	for t: TraitData in Game.content.traits:
		if list.size() >= 7:
			break
		var count: int = t.tiers[0] if not t.tiers.is_empty() else 1
		list.append({"trait": t, "count": count, "tier": t.tier_for(count)})
	assert_eq(list.size(), 7, "the content has 7 traits")
	var host := Control.new()
	host.size = Vector2(1600, 900)
	add_child_autofree(host)
	var scroll := TraitsScroll.new()
	scroll.position = Vector2(26, 140)
	scroll.size = Vector2(300, 440)
	host.add_child(scroll)
	scroll.set_traits(list)
	await wait_process_frames(2)
	var rows: VBoxContainer = scroll.get("_rows")
	assert_eq(rows.get_child_count(), 7, "one row for each trait")
	var bottom: float = scroll.get_global_rect().end.y - 26.0   # the bottom rod
	for r: Node in rows.get_children():
		assert_lt((r as Control).get_global_rect().end.y, bottom + 0.5, "row ends above the bottom rod")
	assert_lt(scroll.get_global_rect().end.y, 900.0 - 104.0, "the scroll stays above the shelf")
