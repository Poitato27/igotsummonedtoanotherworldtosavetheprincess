extends GutTest
## Bond, hearts, Hang Out prices and the once-a-day rule (src/hangout/), and the Hang Out screens.

var p: Profile
var run: RunState


func before_each() -> void:
	p = Profile.new()
	p.path = "user://test_hangout_profile.json"
	run = RunState.new(Game.content, 7, &"isolde")
	run.skip_first_night()
	run.gold = 50
	ShortEvenings.reset("")
	StoryText.reset("")
	StoryText.no_files()


func after_all() -> void:
	StoryText.reset(StoryText.SEEN_PATH)
	StoryText._seen_loaded = false
	Game.run = null
	if FileAccess.file_exists("user://test_hangout_profile.json"):
		DirAccess.remove_absolute("user://test_hangout_profile.json")


func _ids(list: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for x: Variant in list:
		out.append(StringName(x))
	return out


# ---------------------------------------------------------------- bond

func test_fight_win_gives_one_bond_per_unit_once() -> void:
	var r: Dictionary = Bond.fight_won(p, run, _ids([&"isolde", &"isolde", &"tobin"]))
	assert_eq(Bond.bond_of(p, &"isolde"), 1, "copies don't add more")
	assert_eq(Bond.bond_of(p, &"tobin"), 1)
	assert_eq(r.size(), 2)


func test_run_cap_is_40() -> void:
	for i: int in 50:
		Bond.add(p, run, &"maren", 1)
	assert_eq(Bond.bond_of(p, &"maren"), Bond.RUN_CAP)
	assert_true(Bond.full_this_run(run, &"maren"))
	var next_run := RunState.new(Game.content, 8, &"maren")
	next_run.skip_first_night()
	Bond.add(p, next_run, &"maren", 6)
	assert_eq(Bond.bond_of(p, &"maren"), 46, "a new run opens the cap again")


func test_bars_stop_at_their_max() -> void:
	p.bond[&"greta"] = 98
	p.bond[&"tobin"] = 19
	Bond.add(p, run, &"greta", 6)
	Bond.add(p, run, &"tobin", 6)
	assert_eq(Bond.bond_of(p, &"greta"), Bond.HEROINE_MAX)
	assert_eq(Bond.bond_of(p, &"tobin"), Bond.OTHER_MAX)


func test_crossing_a_heart_makes_it_ready() -> void:
	p.bond[&"kes"] = 19
	var r: Dictionary = Bond.add(p, run, &"kes", 1)
	assert_eq(int(r["hearts"]), 1)
	assert_eq(Bond.hearts_ready(p, &"kes"), 1)
	assert_eq(Bond.next_heart(p, &"kes"), 1)
	Bond.add(p, run, &"kes", 1)
	assert_eq(Bond.hearts_ready(p, &"kes"), 1, "no new heart before 40")


func test_other_units_get_no_hearts() -> void:
	p.bond[&"tobin"] = 9
	var r: Dictionary = Bond.add(p, run, &"tobin", 2)
	assert_eq(int(r["hearts"]), 0)
	assert_eq(Bond.next_heart(p, &"tobin"), 0)


func test_heart_thresholds() -> void:
	assert_eq(Bond.hearts_reached(&"isolde", 19), 0)
	assert_eq(Bond.hearts_reached(&"isolde", 20), 1)
	assert_eq(Bond.hearts_reached(&"isolde", 100), 5)
	assert_eq(Bond.hearts_reached(&"isolde", 140), 5)
	assert_eq(Bond.hearts_reached(&"tobin", 20), 2)


# ---------------------------------------------------------------- prices and the day

func test_price_is_3_then_5() -> void:
	assert_eq(Bond.price(p, run), 3)
	var r: Dictionary = Bond.hang_out(p, run, &"wren")
	assert_true(bool(r["ok"]))
	assert_eq(int(r["price"]), 3)
	assert_eq(run.gold, 47)
	assert_eq(Bond.price(p, run), 5)
	Bond.hang_out(p, run, &"sera")
	assert_eq(run.gold, 42)
	assert_eq(int(run.ledger.get("spent", 0)), 8)


func test_great_hall_2_makes_the_first_free() -> void:
	p.buildings[&"great_hall"] = 2
	assert_eq(Bond.price(p, run), 0)
	Bond.hang_out(p, run, &"wren")
	assert_eq(run.gold, 50)
	assert_eq(Bond.price(p, run), 5)
	p.buildings[&"great_hall"] = 1
	run.night += 1
	assert_eq(Bond.price(p, run), 3, "a new day, and level 1 is not free")


func test_once_per_unit_a_day() -> void:
	assert_true(bool(Bond.hang_out(p, run, &"astrid")["ok"]))
	var again: Dictionary = Bond.hang_out(p, run, &"astrid")
	assert_false(bool(again["ok"]))
	assert_ne(String(again["why"]), "")
	assert_eq(Bond.bond_of(p, &"astrid"), 6)
	run.night += 1
	assert_true(bool(Bond.hang_out(p, run, &"astrid")["ok"]), "she's free again the next day")
	assert_eq(Bond.bond_of(p, &"astrid"), 12)


func test_not_enough_gold() -> void:
	run.gold = 2
	var r: Dictionary = Bond.hang_out(p, run, &"elodie")
	assert_false(bool(r["ok"]))
	assert_eq(run.gold, 2)
	assert_eq(Bond.bond_of(p, &"elodie"), 0)


func test_no_run_no_hang_out() -> void:
	assert_false(bool(Bond.hang_out(p, null, &"elodie")["ok"]))


func test_hang_out_plays_the_ready_heart_and_counts_it_seen() -> void:
	p.bond[&"isolde"] = 39
	Bond.add(p, run, &"isolde", 1)   # heart 2 earned in a fight
	p.hearts_seen[&"isolde"] = 1
	p.hearts_ready[&"isolde"] = 1
	var r: Dictionary = Bond.hang_out(p, run, &"isolde")
	assert_eq(int(r["heart"]), 2)
	assert_eq(Bond.hearts_seen(p, &"isolde"), 1, "not seen until the scene has played")
	assert_eq(Bond.hearts_ready(p, &"isolde"), 1)
	Bond.heart_seen(p, &"isolde", 2)
	assert_eq(Bond.hearts_seen(p, &"isolde"), 2)
	assert_eq(Bond.hearts_ready(p, &"isolde"), 0)
	assert_eq(int(r["gained"]), 6)
	assert_eq(Bond.bond_of(p, &"isolde"), 46)
	assert_eq(Bond.status_text(p, run, &"isolde"), "Done today")


func test_short_evening_when_no_heart() -> void:
	var r: Dictionary = Bond.hang_out(p, run, &"maren")
	assert_eq(int(r["heart"]), 0)
	assert_eq(Bond.status_text(p, run, &"greta"), "", "a plain short evening says nothing, so the list isn't 8 times the same words")


func test_hang_out_bond_can_make_a_heart_ready() -> void:
	p.bond[&"sera"] = 16
	var r: Dictionary = Bond.hang_out(p, run, &"sera")
	assert_eq(int(r["heart"]), 0, "the heart wasn't ready when the evening started")
	assert_eq(int(r["hearts"]), 1)
	assert_eq(Bond.next_heart(p, &"sera"), 1)


# ---------------------------------------------------------------- short evenings

func test_short_evenings_load_and_fill_the_name() -> void:
	assert_gt(ShortEvenings.all().size(), 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var lines: Array[String] = ShortEvenings.lines_for(ShortEvenings.pick(&"kes", rng), "Kes")
	assert_gt(lines.size(), 0)
	for l: String in lines:
		assert_false(l.contains("{name}"))


func test_short_evenings_skip_the_last_3() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i: int in 60:
		var seen: Array = ShortEvenings.seen_by(&"wren").duplicate()
		var e: Dictionary = ShortEvenings.pick_for(&"wren", rng)
		assert_false(seen.has(String(e["id"])), "not one of the last 3")
		assert_lte(ShortEvenings.seen_by(&"wren").size(), 3)


# ---------------------------------------------------------------- screens

func test_hangout_screen_opens_with_focus_and_closes() -> void:
	Game.run = run
	var host := Control.new()
	add_child_autofree(host)
	var h: Hangout = Hangout.open(&"maren", host)
	await wait_process_frames(3)
	assert_eq(h.selected, &"maren")
	var f: Control = get_viewport().gui_get_focus_owner()
	assert_not_null(f)
	assert_true(h.is_ancestor_of(f), "focus is on the Hang Out screen")
	h.close()
	await wait_process_frames(2)
	assert_false(is_instance_valid(h))
	Game.run = null


func test_evening_player_steps_through_lines() -> void:
	var d: UnitData = Game.content.unit_by_id(&"kes")
	var lines: Array[String] = ["one", "two"]
	var e: EveningPlayer = EveningPlayer.make(d, lines, "Kes")
	add_child_autofree(e)
	watch_signals(e)
	await wait_process_frames(2)
	e.advance()   # finishes the first line appearing
	e.advance()   # line two
	assert_eq(e.index, 1)
	e.advance()
	e.advance()
	assert_signal_emitted(e, "finished")


func test_bond_line_on_the_result_banner() -> void:
	assert_null(BondLine.make({}))
	var c: Control = BondLine.make({&"isolde": {"gained": 1, "hearts": 1}, &"tobin": {"gained": 1, "hearts": 0}})
	assert_not_null(c)
	assert_eq(c.get_child_count(), 2, "the bond line and one heart line")
	c.free()
	var only_units: Control = BondLine.make({&"tobin": {"gained": 1, "hearts": 0, "chat": 0}})
	assert_null(only_units, "bond for units who aren't heroines isn't shown (no chat reached)")
	var mixed: Control = BondLine.make({&"kes": {"gained": 1, "hearts": 0}, &"tobin": {"gained": 1, "hearts": 0}})
	assert_eq((mixed.get_child(0) as Label).text, "+%d bond: Kes" % Bond.FIGHT_WIN, "only heroines are named")
	mixed.free()


func test_run_save_keeps_bond_count_and_hang_outs() -> void:
	Bond.hang_out(p, run, &"kes")
	var back: RunState = RunState.from_dict(Game.content, JSON.parse_string(JSON.stringify(run.to_dict())))
	assert_eq(int(back.bond_run.get(&"kes", 0)), 6)
	assert_true(Bond.done_today(back, &"kes"))
	assert_eq(Bond.price(p, back), Bond.PRICE_MORE)


# ---------------------------------------------------------------- written scenes (data/text/hearts.json ...)

func _open_with_heart_ready(id: StringName) -> Hangout:
	Game.run = run
	p.bond[id] = 20
	p.hearts_ready[id] = 1
	var saved: Profile = Game.profile
	Game.profile = p
	var h: Hangout = Hangout.open(id, self)
	await wait_process_frames(2)
	Game.profile = saved
	h.profile = p
	return h


func test_heart_counts_seen_only_when_its_scene_ends() -> void:
	StoryText.set_data(StoryText.HEARTS, {"hearts": {"isolde": {"1": [{"who": "isolde", "line": "Bread again?"}, {"who": "you", "line": "Always."}]}}})
	assert_eq(Bond.status_text(p, run, &"isolde"), "")
	p.hearts_ready[&"isolde"] = 1
	assert_eq(Bond.status_text(p, run, &"isolde"), "Heart 1 ready")
	var h: Hangout = await _open_with_heart_ready(&"isolde")
	h.selected = &"isolde"
	h.call("_hang_out")
	var pl: EveningPlayer = h.get("_player")
	assert_not_null(pl)
	assert_eq(pl.lines, ["Bread again?", "Always."] as Array[String])
	assert_eq(pl.speakers[1], "You")
	assert_eq(Bond.hearts_seen(p, &"isolde"), 0, "quitting during the scene would keep it ready")
	pl.skip()
	assert_eq(Bond.hearts_seen(p, &"isolde"), 1)
	assert_eq(Bond.hearts_ready(p, &"isolde"), 0)
	h.close()
	await wait_process_frames(2)
	Game.run = null


func test_adult_placeholder_never_shows_in_the_base_game() -> void:
	StoryText.set_data(StoryText.HEARTS, {"hearts": {"kes": {"3": [{"who": "kes", "line": "Stay?"},
			{"adult": "[ADULT SCENE: Kes, first night]"}, {"who": "", "line": "Morning comes."}]}}})
	var beats: Array[Dictionary] = StoryText.heart(&"kes", 3)
	assert_eq(beats.size(), 2, "the adult beat is left out")
	for b: Dictionary in beats:
		assert_false(String(b["line"]).contains("ADULT"), "no placeholder text on screen")
	assert_eq(String(beats[1]["line"]), "Morning comes.")


func test_unwritten_heart_says_so_and_stays_ready() -> void:
	StoryText.set_data(StoryText.HEARTS, null)
	var h: Hangout = await _open_with_heart_ready(&"maren")
	assert_eq(Bond.status_text(p, run, &"maren"), "Heart 1 coming soon", "you see it before you pay")
	h.selected = &"maren"
	h.call("_hang_out")
	var pl: EveningPlayer = h.get("_player")
	assert_eq(pl.lines, [StoryText.NOT_WRITTEN] as Array[String])
	assert_false(pl.lines[0].begins_with("["), "no bracket note in a build")
	pl.skip()
	assert_eq(Bond.hearts_seen(p, &"maren"), 0)
	assert_eq(Bond.next_heart(p, &"maren"), 1, "the heart waits for its story")
	h.close()
	await wait_process_frames(2)
	Game.run = null


func test_other_units_have_no_hang_out_and_play_chats_on_the_result() -> void:
	var r: Dictionary = Bond.hang_out(p, run, &"tobin")
	assert_false(bool(r["ok"]), "Hang Out is for the heroines")
	assert_eq(run.gold, 50)
	p.bond[&"tobin"] = 9
	var g: Dictionary = Bond.fight_won(p, run, _ids([&"tobin"]))
	assert_eq(int((g[&"tobin"] as Dictionary)["chat"]), 0, "no unit_chats.json: nothing to play")
	assert_eq(Bond.hearts_seen(p, &"tobin"), 1, "the step is passed anyway")
	StoryText.set_data(StoryText.UNIT_CHATS, {"chats": {"tobin": {"1": "Step one.", "2": "Good fight, my lord."}}})
	p.bond[&"tobin"] = 19
	g = Bond.fight_won(p, run, _ids([&"tobin"]))
	assert_eq(int((g[&"tobin"] as Dictionary)["chat"]), 2)
	assert_eq(Bond.hearts_seen(p, &"tobin"), 2, "it plays on the result, so it counts as seen")
	assert_true(BondLine.has_chat(g))
	var c: Control = BondLine.make(g)
	assert_not_null(c, "a chat shows even with no heroine named")
	assert_eq((c.get_child(0) as Label).text, "Good fight, my lord.")
	c.free()


func test_hang_out_list_is_heroines_only() -> void:
	Game.run = run
	run.bench[0] = OwnedUnit.new(Game.content.unit_by_id(&"tobin"), 1, 0)
	StoryText.set_data(StoryText.UNIT_CHATS, {"tobin": {"1": [{"who": "tobin", "line": "Hi."}]}})
	var h: Hangout = Hangout.open(&"", self)
	await wait_process_frames(2)
	assert_false((h.get("_cards") as Dictionary).has(&"tobin"))
	assert_eq((h.get("_cards") as Dictionary).size(), Bond.HEROINES.size())
	h.close()
	await wait_process_frames(2)
	Game.run = null


func test_great_hall_1_makes_the_first_of_the_run_free() -> void:
	p.buildings[&"great_hall"] = 1
	assert_eq(Bond.price(p, run), 0)
	Bond.hang_out(p, run, &"wren")
	assert_eq(run.gold, 50)
	assert_eq(Bond.price(p, run), 5, "the second that day")
	run.night += 1
	assert_eq(Bond.price(p, run), 3, "only the first of the run")


func test_favorite_moments_from_seen_hearts() -> void:
	StoryText.set_data(StoryText.HEARTS, {"hearts": {"kes": {"1": ["a", "b", "c", "d"]}},
			"favorite_moments": {"kes": {"1": [{"title": "Starlings", "from": 1, "to": 2}, {"title": "Too far", "from": 3, "to": 9}]}}})
	assert_true(Bond.favorite_moments(p, &"kes").is_empty(), "heart 1 not seen yet")
	p.hearts_seen[&"kes"] = 1
	var m: Array[Dictionary] = Bond.favorite_moments(p, &"kes")
	assert_eq(m.size(), 1, "a moment past the scene's end is dropped")
	assert_eq(String(m[0]["title"]), "Starlings")
	var lines: Array[Dictionary] = Bond.moment_lines(&"kes", m[0])
	assert_eq(lines.size(), 2)
	assert_eq(String(lines[0]["line"]), "b")


func test_hang_out_offers_the_favorite_moment_pick() -> void:
	StoryText.set_data(StoryText.HEARTS, {"hearts": {"kes": {"1": ["a", "b", "c"]}},
			"favorite_moments": {"kes": {"1": [{"title": "Starlings", "from": 0, "to": 1}]}}})
	p.hearts_seen[&"kes"] = 1
	Game.run = run
	var keep: Profile = Bond._fallback
	var h: Hangout = Hangout.open(&"kes", self)
	await wait_process_frames(2)
	h.profile = p
	h.selected = &"kes"
	h.call("_hang_out")
	assert_true(h.has_node("MomentPick"), "a pick: a short evening or her favorite moment")
	var buttons: Array[Node] = h.get_node("MomentPick").find_children("*", "IronButton", true, false)
	assert_eq(buttons.size(), 2)
	(buttons[1] as IronButton).pressed.emit()
	var pl: EveningPlayer = h.get("_player")
	assert_not_null(pl)
	assert_eq(pl.lines.size(), 2, "the moment's two beats")
	pl.skip()
	await wait_process_frames(2)
	h.close()
	await wait_process_frames(2)
	Bond._fallback = keep
	Game.run = null


func test_story_text_lines_and_speakers() -> void:
	var l: Array[Dictionary] = StoryText.lines_from([{"who": "kes", "line": "Hi."}, "Night falls.", {"who": "you"}])
	assert_eq(l.size(), 2, "an entry with no line is dropped")
	assert_eq(StoryText.speaker_name("kes"), "Kes")
	assert_eq(StoryText.speaker_name(""), "")
	assert_eq(StoryText.speaker_name("you"), "You")
	StoryText.set_data(StoryText.RUN_END, {"kes": {"won": "Woods now.", "lost": "Next time."}})
	assert_eq(StoryText.run_end_line(&"kes", true), "Woods now.")
	assert_eq(StoryText.run_end_line(&"kes", false), "Next time.")
	assert_eq(StoryText.run_end_line(&"maren", true), "")
	var rng := RandomNumberGenerator.new()
	assert_true(StoryText.dawn_line([&"kes"] as Array[StringName], "", rng).is_empty(), "no file: no dawn line")
	StoryText.set_data(StoryText.DAWN, {"kes": {"breached": ["The wall has a hole."], "any": ["Morning."]}})
	assert_eq(StoryText.dawn_line([&"kes"] as Array[StringName], "breached", rng)["line"], "The wall has a hole.")
	assert_eq(StoryText.dawn_line([&"kes"] as Array[StringName], "clean", rng)["line"], "Morning.")
	assert_true(StoryText.dawn_line([&"maren"] as Array[StringName], "", rng).is_empty())


func test_seen_marks_persist_in_memory() -> void:
	assert_false(StoryText.seen("arrival"))
	StoryText.mark_seen("arrival")
	assert_true(StoryText.seen("arrival"))
