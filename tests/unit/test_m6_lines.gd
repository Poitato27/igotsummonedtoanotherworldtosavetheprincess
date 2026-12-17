## M6 part 2: her short lines (no repeats, reacting dawn, run end), the welcome chat and the story text (GDD §7).
extends GutTest

const K = preload("res://tests/fight_test_kit.gd")

const ROMANCE: Array[StringName] = [&"knight_commander", &"court_mage", &"merc_captain", &"royal_physician",
	&"flame_spellblade", &"gate_warden", &"wildfire_scout", &"winter_duchess"]

var cs: ContentSet
var dc: DayContent


func before_all() -> void:
	cs = K.run1()
	dc = load("res://data/day_content.tres")


func _run(run_number: int) -> RunState:
	var p := Profile.new()
	p.runs_started = run_number - 1
	return RunState.start(cs, dc, p, &"knight_commander", 4242)


func test_no_line_repeats_until_all_played() -> void:
	for id: StringName in ROMANCE:
		for kind: String in ["night_end", "hang_out"]:
			for hearts: int in [0, 2, 4]:
				var played := PackedStringArray()
				var seen: Dictionary = {}
				var n: int = 2 if kind == "night_end" else 6
				for i: int in n:
					var l: Dictionary = PartnerLines.pick(id, kind, hearts, played)
					assert_false(l.is_empty(), "%s %s set %s is written" % [id, kind, PartnerLines.line_set(hearts)])
					assert_false(seen.has(l.get("key", "")), "%s: no repeat before every line played" % id)
					seen[l.get("key", "")] = true
				var again: Dictionary = PartnerLines.pick(id, kind, hearts, played)
				assert_true(seen.has(again.get("key", "")), "then the set starts over")


func test_line_sets_by_heart_level() -> void:
	assert_eq(PartnerLines.line_set(0), "a")
	assert_eq(PartnerLines.line_set(1), "a")
	assert_eq(PartnerLines.line_set(3), "b")
	assert_eq(PartnerLines.line_set(5), "c")


func test_every_romance_option_has_its_voiced_and_lost_lines() -> void:
	for id: StringName in ROMANCE:
		for k: String in ["dawn_breached", "dawn_ask_done", "dawn_heavy_loss", "dawn_clean", "run_won_strong",
				"run_won_damaged", "run_won_breached", "run_lost_early", "run_lost_n3", "run_lost_n4",
				"heart_1", "heart_5"]:
			assert_false(PartnerLines.voiced(id, k).is_empty(), "%s %s" % [id, k])
		assert_false(WritingTable.find(PartnerLines.TEXT, "key", "%s_fight_lost" % id).is_empty())
		assert_false(ChatBook.view("welcome_%s" % id, cs).is_empty(), "%s welcome chat" % id)


func test_reacting_dawn_order() -> void:
	var r: RunState = _run(2)
	r.night = 2
	r.last_night_ask_done = true
	r.castle_lost_last_night = 12
	r.last_night_losses = 0
	assert_eq(PartnerLines.reacting_dawn_key(r, true), "dawn_breached")
	assert_eq(PartnerLines.reacting_dawn_key(r, false), "dawn_ask_done")
	r.last_night_ask_done = false
	assert_eq(PartnerLines.reacting_dawn_key(r, false), "dawn_heavy_loss")
	r.castle_lost_last_night = 3
	assert_eq(PartnerLines.reacting_dawn_key(r, false), "dawn_clean")
	r.last_night_losses = 1
	assert_eq(PartnerLines.reacting_dawn_key(r, false), "")
	r.night = 1
	r.last_night_losses = 0
	assert_eq(PartnerLines.reacting_dawn_key(r, false), "", "no last night on day 1")


func test_run_end_line() -> void:
	var r: RunState = _run(2)
	r.won = true
	r.castle_health = r.castle_max
	assert_eq(PartnerLines.run_end_key(r), "run_won_strong")
	r.castle_health = 1
	assert_eq(PartnerLines.run_end_key(r), "run_won_breached")
	r.won = false
	r.night = 2
	assert_eq(PartnerLines.run_end_key(r), "run_lost_early")
	r.night = 4
	assert_eq(PartnerLines.run_end_key(r), "run_lost_n4")


func test_welcome_chat_first_on_run1_day2_once() -> void:
	var r: RunState = _run(1)
	r.night = 2
	var seen := PackedStringArray()
	var q: PackedStringArray = ChatBook.dawn_queue(r, seen)
	assert_eq(q[0], "welcome_knight_commander")
	seen.append(q[0])
	assert_false(ChatBook.dawn_queue(r, seen).has("welcome_knight_commander"), "plays once")
	var r2: RunState = _run(2)
	r2.night = 2
	assert_false(ChatBook.dawn_queue(r2, PackedStringArray()).has("welcome_knight_commander"), "run 1 only")
	assert_eq(ChatBook.view("welcome_knight_commander", cs)["title"], "Welcome")


func test_normal_hang_out_pool_line() -> void:
	for u: UnitData in cs.units:
		if not u.is_romance() and not u.classes.is_empty():
			assert_ne(PartnerLines.pool_line(u, 1), "", "%s has a Hang Out line" % u.id)


func test_story_text() -> void:
	for k: String in ["intro_1", "intro_5", "run_won_title", "run_won_text", "run_lost_title", "run_lost_text"]:
		assert_ne(PartnerLines.story(k), "", k)


func test_last_night_saved() -> void:
	var r: RunState = _run(2)
	r.last_night_losses = 2
	r.last_night_ask_done = true
	var b: RunState = RunState.from_dict(cs, dc, JSON.parse_string(JSON.stringify(r.to_dict())))
	assert_eq(b.last_night_losses, 2)
	assert_true(b.last_night_ask_done)


func test_new_settings_save_and_load() -> void:
	var s := Settings.new()
	s.voice_on = false
	s.fight_speed = 0
	s.result_longer = true
	s.partner_lines = 1
	s.line_time_pm = 1500
	s.twice_ms = 1000
	s.reduced_motion = true
	s.skip_scenes = true
	s.hide_gallery = true
	s.advice = 2
	var path: String = "user://test_settings_m6.cfg"
	s.save_file(path)
	var t := Settings.new()
	t.load_file(path)
	DirAccess.remove_absolute(path)
	assert_false(t.voice_on)
	assert_eq(t.fight_speed, 0)
	assert_true(t.result_longer)
	assert_eq(t.partner_lines, 1)
	assert_eq(t.line_time_pm, 1500)
	assert_eq(t.twice_ms, 1000)
	assert_true(t.reduced_motion and t.skip_scenes and t.hide_gallery)
	assert_eq(t.advice, 2)


func test_partner_lines_setting() -> void:
	var s := Settings.new()
	assert_true(s.shows_line("hang_out"))
	s.partner_lines = 1
	assert_true(s.shows_line("dawn"))
	assert_true(s.shows_line("run_end"))
	assert_false(s.shows_line("night_end"))
	s.partner_lines = 2
	assert_false(s.shows_line("dawn"))


func test_five_events_in_play() -> void:
	var on: Array[StringName] = []
	for e: DayEventData in dc.events:
		if e.enabled:
			on.append(e.id)
	assert_eq(on.size(), 5, "5 events for 1.0 (An Old Friend is cut)")
	assert_false(on.has(&"an_old_friend"))


func test_new_this_run_card_rows() -> void:
	var per_run: Dictionary = {}
	for r: Dictionary in WritingTable.rows("new_this_run.csv"):
		var n: int = int(r["run"])
		per_run[n] = int(per_run.get(n, 0)) + 1
	for n: int in [2, 3, 4]:
		assert_true(per_run.has(n), "run %d has a New this run card" % n)
		assert_lte(int(per_run.get(n, 0)), 2, "max 2 new things a run")


func test_assist_changed_at_dawn() -> void:
	var r: RunState = _run(2)
	r.difficulty = 2
	var max_before: int = r.castle_max
	r.set_assist(20, 850, RunState.Retry.OFF)
	assert_eq(r.castle_max, max_before + 20)
	assert_eq(r.difficulty, 0, "Assist puts the run on Normal")
	assert_true(r.assisted())
	r.set_assist(0, 1000, RunState.Retry.OFF)
	assert_eq(r.castle_max, max_before)
	assert_false(r.assisted())
	var o: NightOptions = r.night_options() if r.has_method("night_options") else null
	if o != null:
		assert_eq(o.difficulty_pm, 1000)
