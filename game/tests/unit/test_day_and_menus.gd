extends GutTest
## The day screen's rules (run map, Ready to buy order, pay back, team size, goal), the run end (Renown rows
## that add up, the story line, the advisor's line), the title's Gallery and Tips, the castle grounds' map
## steps and next build, the boon cards and the arrival scene.

var _saved_profile: Profile


func before_each() -> void:
	Game.run = null
	Game.night = null
	StoryText.reset("")
	StoryText.no_files()
	_saved_profile = Game.profile
	Game.profile = Profile.new()
	Game.profile.path = "user://test_day_and_menus_profile.json"


func after_each() -> void:
	Game.profile = _saved_profile
	Game.run = null
	Game.night = null


func after_all() -> void:
	StoryText.reset(StoryText.SEEN_PATH)
	StoryText._seen_loaded = false
	if FileAccess.file_exists("user://test_day_and_menus_profile.json"):
		DirAccess.remove_absolute("user://test_day_and_menus_profile.json")


func _run(night: int, seed_: int = 11) -> RunState:
	var r := RunState.new(Game.content, seed_, &"isolde")
	r.skip_first_night()
	r.night = night
	r.gold = 60
	return r


func _day() -> Node:
	var scene: Node = (load("res://scenes/day.tscn") as PackedScene).instantiate()
	add_child_autofree(scene)
	await wait_process_frames(2)
	return scene


# ---------------------------------------------------------------- day

func test_run_map_marks_every_night_kind_with_a_tip() -> void:
	Game.run = _run(1)
	var scene: Node = await _day()
	var banner: NightBanner = scene.get("_banner")
	assert_eq(banner.pip_kinds.size(), 10)
	assert_eq(banner.pip_kinds[2], &"hard", "night 3 is hard")
	assert_eq(banner.pip_kinds[7], &"hard", "night 8 is hard")
	assert_eq(banner.pip_kinds[4], &"boss")
	assert_true(banner.pip_tips[7].begins_with("Night 8: a hard night"), banner.pip_tips[7])
	var mods: int = Game.run.modifiers_for(8).size()
	if mods > 0:
		assert_true(banner.pip_tips[7].contains("%d night modifier" % mods))
	assert_eq(banner.pip_at(Vector2(NightBanner.PIP_X0 + NightBanner.PIP_W * 7 + 10, 50)), 7)
	assert_eq(banner.call("_get_tooltip", Vector2(NightBanner.PIP_X0 + NightBanner.PIP_W * 7 + 10, 50)), banner.pip_tips[7])


func test_tonight_panel_has_a_line_for_each_new_twist() -> void:
	for id: StringName in [&"mud", &"short_night", &"horde"]:
		var found: bool = false
		for seed_: int in 200:
			var r := _run(1, seed_)
			for n: int in [2, 3, 4, 6, 7, 8, 9]:
				if r.has_modifier(n, id):
					r.night = n
					Game.run = r
					var scene: Node = await _day()
					var tonight: Control = scene.get("_tonight")
					var text: String = ""
					for c: Node in tonight.find_children("*", "RichTextLabel", true, false):
						text += (c as RichTextLabel).get_parsed_text() + "\n"
					var m: NightModifierData = null
					for x: NightModifierData in r.modifiers_for(n):
						if x.id == id:
							m = x
					assert_true(text.contains("%s: %s" % [m.display_name, m.rule_text]), "%s in the Tonight panel: %s" % [id, text])
					scene.queue_free()
					found = true
					break
			if found:
				break
		assert_true(found, "%s rolls in 200 seeds" % id)


func test_best_camp_order_comes_first() -> void:
	var r := _run(4)
	r.buildings[&"armory"] = 1
	r.buildings[&"kitchens"] = 1
	var et: EnemyTypeData = r.enemy_type_for(r.night)
	var list: Array[DayBuy] = preload("res://scenes/day.gd").sorted_buys(r)
	assert_gt(list.size(), 1)
	var best: Array[DayBuy] = []
	for b: DayBuy in r.ready_to_buy():
		if preload("res://scenes/day.gd").best_tonight(b, et):
			best.append(b)
	if et != null and et.id != &"ambushers":
		assert_eq(best.size(), 1, "one Camp order fits %s" % et.display_name)
		assert_eq(list[0].id, best[0].id, "the Camp order for tonight's enemy type is first")


func test_savings_too_late_to_pay_back() -> void:
	var day: GDScript = preload("res://scenes/day.gd")
	var savings := DayBuy.new(&"savings", "Savings", "", 10, &"bank", &"run")
	assert_true(day.pays_back(_run(2), savings))
	assert_false(day.pays_back(_run(9), savings), "2 nights of 2 gold can't pay back 10")
	var interest := DayBuy.new(&"interest", "Interest", "", 10, &"bank", &"run")
	assert_false(day.pays_back(_run(9), interest))
	var r := _run(9)
	var list: Array[DayBuy] = day.sorted_buys(r)
	assert_ne(list[0].id, &"savings", "a buy that can't pay back goes last")


func test_team_line_and_goal() -> void:
	var day: GDScript = preload("res://scenes/day.gd")
	assert_eq(day.team_line(_run(1)), "3 units on the board tonight, 4 from night 2.")
	assert_eq(day.team_line(_run(10)), "8 units on the board tonight.")
	assert_true(day.goal_line(_run(1)).begins_with("Hold the castle for 10 nights."))


func test_first_day_is_simpler() -> void:
	Game.run = _run(1)
	Game.run.buildings[&"armory"] = 1
	var scene: Node = await _day()
	assert_true(scene.call("first_day"))
	var rows: int = 0
	for c: Node in (scene.get("_buys") as Node).get_children():
		if c.get_script() != null and c is PeriodButton and c.get("effect") != null:
			rows += 1
	assert_lte(rows, 2, "day 1 shows at most 2 buys")
	Game.profile.runs_played = 5
	scene.call("refresh")
	assert_false(scene.call("first_day"), "not after your first runs")


func test_interest_row_only_when_owned() -> void:
	Game.run = _run(2)
	var scene: Node = await _day()
	var ledger: GridContainer = scene.get("_ledger")
	var names: PackedStringArray = []
	for c: Node in ledger.get_children():
		if c is Label and not c.is_queued_for_deletion():
			names.append((c as Label).text)
	assert_false(names.has("Interest"))
	Game.run.has_interest = true
	scene.call("refresh")
	names.clear()
	for c: Node in ledger.get_children():
		if c is Label and not c.is_queued_for_deletion():
			names.append((c as Label).text)
	assert_true(names.has("Interest"))


func test_dawn_view_follows_castle_health() -> void:
	assert_eq(ViewGrade.damage_for(60, 60), ViewGrade.Damage.STRONG)
	assert_eq(ViewGrade.damage_for(45, 60), ViewGrade.Damage.STRONG)
	assert_eq(ViewGrade.damage_for(44, 60), ViewGrade.Damage.DAMAGED)
	assert_eq(ViewGrade.damage_for(22, 60), ViewGrade.Damage.BREACHED)
	Game.run = _run(3)
	Game.run.castle_health = 10
	var scene: Node = await _day()
	assert_eq((scene.get("_grade") as ViewGrade).damage, ViewGrade.Damage.BREACHED)


func test_dawn_line_shows_only_with_the_file() -> void:
	Game.run = _run(2)
	Game.run.board[Hex.index(Vector2i(3, 4))] = OwnedUnit.new(Game.content.unit_by_id(&"kes"), 1, 0)
	var scene: Node = await _day()
	assert_false((scene.get("_dawn_bubble") as Control).visible)
	StoryText.set_data(StoryText.DAWN, {"kes": ["Morning, lord."]})
	scene.call("refresh")
	assert_true((scene.get("_dawn_bubble") as Control).visible)
	assert_true((scene.get("_dawn_text") as RichTextLabel).text.contains("Morning, lord."))


# ---------------------------------------------------------------- run end

func test_renown_rows_add_up_on_every_level() -> void:
	var run_end: GDScript = preload("res://scenes/run_end.gd")
	for level: int in [0, 1, 3, 5]:
		var r := RunState.new(Game.content, 5, &"isolde", level)
		r.skip_first_night()
		r.night = 7
		r.fights_won = 23
		r._finish(false)
		var sum: int = 0
		for row: Array in run_end.renown_rows(r):
			sum += int(row[2])
		assert_eq(sum, r.renown_earned(), "level %d rows add up" % level)
		if level > 0:
			assert_string_contains(String(run_end.renown_rows(r).back()[0]), "Danger %d" % level)


func test_story_line_night_0_is_the_first_night() -> void:
	var run_end: GDScript = preload("res://scenes/run_end.gd")
	var r := RunState.new(Game.content, 5, &"isolde")
	r.night = 0
	r._finish(false)
	assert_true(run_end.story_line(r).contains("first night"))
	var r1 := RunState.new(Game.content, 5, &"isolde")
	r1.night = 1
	r1._finish(false)
	assert_false(run_end.story_line(r1).contains("first night"), "night 1 isn't the first night")
	assert_true(run_end.story_line(r1).contains("night 1"))


func test_advisor_line_from_the_writer_file() -> void:
	var run_end: GDScript = preload("res://scenes/run_end.gd")
	assert_eq(run_end.advisor_line(&"kes", true), run_end.FALLBACK_WON)
	assert_eq(run_end.advisor_line(&"kes", false), run_end.FALLBACK_LOST)
	StoryText.set_data(StoryText.RUN_END, {"kes": {"won": "A very long walk now.", "lost": "Out of the walls."}})
	assert_eq(run_end.advisor_line(&"kes", true), "A very long walk now.")


func test_run_end_focus_goes_to_the_castle_when_you_can_build() -> void:
	Game.profile.renown = 500
	Game.run = _run(4)
	Game.run._finish(false)
	var scene: Node = (load("res://scenes/run_end.tscn") as PackedScene).instantiate()
	add_child_autofree(scene)
	await wait_process_frames(2)
	assert_eq(get_viewport().gui_get_focus_owner(), scene.get("_castle"))


# ---------------------------------------------------------------- title, castle, boons, arrival

func test_title_has_gallery_and_tips() -> void:
	var scene: Node = (load("res://scenes/title.tscn") as PackedScene).instantiate()
	add_child_autofree(scene)
	await wait_process_frames(2)
	assert_not_null(scene.get("_gallery_item"))
	assert_not_null(scene.get("_tips_item"))
	scene.call("_open_gallery")
	await wait_process_frames(1)
	assert_not_null(scene.get("_sub"), "the Gallery opens, empty is fine")
	scene.call("_close_page")
	scene.call("_open_tips")
	await wait_process_frames(1)
	assert_not_null(scene.get("_tips_scroll"))
	scene.call("_close_page")
	assert_null(scene.get("_sub"))


func test_gallery_lists_seen_hearts() -> void:
	Game.profile.hearts_seen[&"greta"] = 2
	var saved: Profile = Game.profile
	var scene: Node = (load("res://scenes/title.tscn") as PackedScene).instantiate()
	add_child_autofree(scene)
	await wait_process_frames(2)
	scene.call("_open_gallery")
	await wait_process_frames(1)
	var hearts: int = 0
	for n: Node in (scene.get("_sub") as Node).find_children("*", "IronButton", true, false):
		if (n as IronButton).text.begins_with("Heart"):
			hearts += 1
	assert_eq(hearts, 2)
	Game.profile = saved


func test_castle_map_steps_by_position() -> void:
	var pts: Dictionary = {&"a": Vector2(100, 100), &"b": Vector2(300, 110), &"c": Vector2(160, 400), &"d": Vector2(500, 90)}
	assert_eq(CastleGrounds.nearest_in(pts, &"a", Vector2.RIGHT), &"b", "nearest to the right, not list order")
	assert_eq(CastleGrounds.nearest_in(pts, &"b", Vector2.LEFT), &"a")
	assert_eq(CastleGrounds.nearest_in(pts, &"a", Vector2.DOWN), &"c")
	assert_eq(CastleGrounds.nearest_in(pts, &"a", Vector2.LEFT), &"", "nothing that way")


func test_next_build_names_the_cheapest() -> void:
	var p := Profile.new()
	p.renown = 0
	var nb: Dictionary = CastleGrounds.next_build(p)
	assert_false(nb.is_empty())
	assert_false(bool(nb["can"]))
	p.renown = 1000
	nb = CastleGrounds.next_build(p)
	assert_true(bool(nb["can"]))
	assert_eq(Castle.why_not(p, nb["id"]), "")


func test_boon_cards_have_pictures() -> void:
	var kinds: Dictionary = {}
	for b: BoonData in Game.content.boons if Game.content.get("boons") != null else []:
		kinds[preload("res://scenes/boon.gd").BoonCard.icon_kind(b)] = true
	var r := _run(6)
	for b: BoonData in r.boon_choices():
		kinds[preload("res://scenes/boon.gd").BoonCard.icon_kind(b)] = true
	assert_gt(kinds.size(), 0)
	assert_false(kinds.has(&"star") and kinds.size() == 1, "not every boon gets the same picture")


func test_arrival_plays_only_on_the_first_run_with_the_file() -> void:
	var nr: GDScript = preload("res://scenes/new_run.gd")
	assert_false(nr.plays_arrival(), "no arrival.json: skip it")
	StoryText.set_data(StoryText.ARRIVAL, {"lines": [{"who": "", "line": "You were told there'd be a princess."}]})
	assert_true(nr.plays_arrival())
	StoryText.mark_seen("arrival")
	assert_false(nr.plays_arrival(), "once")
	StoryText.reset("")
	StoryText.set_data(StoryText.ARRIVAL, {"lines": ["x"]})
	Game.profile.runs_played = 1
	assert_false(nr.plays_arrival(), "first run only")


func test_new_run_plays_arrival_then_starts() -> void:
	StoryText.set_data(StoryText.ARRIVAL, [{"who": "isolde", "line": "Welcome to Greywall."}])
	var scene: Node = (load("res://scenes/new_run.tscn") as PackedScene).instantiate()
	var started: Array = []
	scene.set("starter", func(a: StringName, d: int) -> void: started.append(a))
	add_child_autofree(scene)
	await wait_process_frames(2)
	scene.call("start_run")
	assert_eq(started.size(), 0, "the scene plays first")
	var pl: EveningPlayer = scene.get("_arrival")
	assert_not_null(pl)
	pl.skip()
	assert_eq(started.size(), 1)
	assert_true(StoryText.seen("arrival"))
