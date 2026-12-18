extends GutTest
## The tutorial run, the build tutorial, the tips and the pacing of new buys (GDD sections 2 rule 11 and 7).

const PATH := "user://test_tutorial_profile.json"

var _saved: Profile


func before_each() -> void:
	_saved = Game.profile
	Game.run = null
	Game.night = null
	Tips.clear()
	Tips.profile_override = null
	StoryText.reset("")
	StoryText.no_files()


func after_each() -> void:
	Tips.clear()
	Tips.profile_override = null
	Game.profile = _saved
	Game.run = null
	Game.night = null
	for p: String in [PATH, PATH + ".bak", PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func after_all() -> void:
	StoryText.reset(StoryText.SEEN_PATH)
	StoryText._seen_loaded = false


## A new player's profile, as the game makes it on the first start.
func _new_player() -> Profile:
	var p := Profile.load_or_new(PATH)
	return p


## A new player after the tutorial run, before the build tutorial.
func _after_tutorial_run() -> Profile:
	var p := _new_player()
	p.tutorial_done = true
	return p


func _bot_night(r: RunState) -> NightState:
	var ns: NightState = r.start_night()
	var guard: int = 0
	while not ns.is_over() and guard < 20:
		RunBot.prep(ns)
		var setup: FightSetup = ns.start_fight()
		setup.record_events = false
		ns.finish_fight(CombatSim.new(setup).run())
		guard += 1
	return ns


# ---------------------------------------------------------------- profile

func test_a_new_player_gets_the_guided_start() -> void:
	var p := _new_player()
	assert_true(p.guided)
	assert_false(p.castle_built, "the castle starts bare")
	assert_false(p.tutorial_done)
	assert_true(Tutorial.needed(p))
	assert_false(Tutorial.needed(Profile.new()), "profiles made in code skip it")


func test_players_from_before_the_tutorial_are_past_it() -> void:
	var p := Profile.new()
	p.from_dict({"runs_played": 3, "renown": 40, "tutorial_done": false})
	assert_true(p.tutorial_done)
	assert_true(p.castle_built)
	assert_false(p.guided)
	assert_false(Tutorial.needed(p))
	assert_eq(Castle.level(p, &"barracks"), 1, "their free buildings stand")
	assert_true(Pacing.is_open(p, &"loan"), "every buy is open for them")
	var q := Profile.new()
	q.from_dict({"runs_played": 0})
	assert_true(q.guided, "a saved profile with no runs gets the guided start")


func test_new_fields_survive_a_save() -> void:
	var p := _new_player()
	p.tips_seen = ["shop", "bench"]
	p.buys_open = ["savings"]
	p.pace = {"run": "5", "count": 1, "night": 2, "id": "muster"}
	p.save()
	var q := Profile.load_or_new(PATH)
	assert_eq(q.to_dict(), p.to_dict())
	assert_true(q.guided)
	assert_false(q.castle_built)


# ---------------------------------------------------------------- the tutorial run

func test_tutorial_run_setup() -> void:
	var r := TutorialRun.make(Game.content, 7)
	assert_eq(r.advisor, &"isolde", "no advisor pick: Isolde")
	assert_eq(r.fights_in_night(0), 6)
	assert_eq(r.building_level(&"barracks"), 0, "the castle is bare")
	assert_eq(r.board.size(), 1)
	var o: OwnedUnit = r.board.values()[0]
	assert_eq(o.data.id, &"isolde", "Isolde is on the board")
	assert_eq(o.paid, 0, "for free")
	var ns: NightState = r.start_night()
	assert_eq(ns.fights(), 6)
	assert_eq(r.team_size(), TutorialRun.TEAM[0])
	var ids: Array = []
	for d: UnitData in ns.shop:
		ids.append(d.id)
		assert_true(d.cost <= 2, "the shop sells only 1- and 2-cost units")
	assert_eq(ids, TutorialRun.SHOPS[0], "fight 1's shop is set")
	assert_eq(ns.wave_for(1).size(), 2)
	ns.fight = 6
	assert_true(ns.is_elite_fight(), "fight 6 is the small elite fight")
	var elite: bool = false
	for p: UnitPlacement in ns.wave_for(6):
		elite = elite or p.data.threat == 2
	assert_true(elite)
	ns.fight = 1


func test_fight_four_offers_a_star_up() -> void:
	var r := TutorialRun.make(Game.content, 3)
	var wren: UnitData = Game.content.unit_by_id(&"nell")
	r.bench[0] = OwnedUnit.new(wren, 1, 1)
	var shop: Array[UnitData] = []
	shop.resize(5)
	assert_true(r.fill_shop(shop, 4, 0))
	var n: int = 0
	for d: UnitData in shop:
		if d == wren:
			n += 1
	assert_eq(n, 3, "three copies of the unit you own")
	assert_false(r.fill_shop(shop, 5, 0), "fight 5 rolls as usual")


func test_tutorial_run_ends_after_six_fights_with_no_day_and_no_renown() -> void:
	var r := TutorialRun.make(Game.content, 11)
	var ns: NightState = _bot_night(r)
	assert_true(ns.is_over())
	assert_true(r.is_over(), "the run ends after the night")
	assert_false(r.won())
	assert_eq(r.night, 0)
	assert_eq(r.renown_earned(), 0)
	assert_true(ns.wins >= 4, "the bot wins most tutorial fights (%d)" % ns.wins)


func test_tutorial_run_saves_and_loads() -> void:
	var r := TutorialRun.make(Game.content, 21)
	var ns: NightState = r.start_night()
	RunBot.prep(ns)
	var setup: FightSetup = ns.start_fight()
	setup.record_events = false
	ns.finish_fight(CombatSim.new(setup).run())
	var d: Dictionary = JSON.parse_string(JSON.stringify(r.to_dict()))
	var back: RunState = RunState.from_dict(Game.content, d)
	assert_true(back is TutorialRun)
	assert_eq(back.night_state.fight, 2)
	assert_eq(back.fights_in_night(0), 6)
	assert_eq(back.team_size(), TutorialRun.TEAM[1])


func test_paying_the_tutorial_run() -> void:
	var p := _new_player()
	Game.profile = p
	Game.run = TutorialRun.make(Game.content, 5)
	_bot_night(Game.run)
	Game.call("_pay_run_end")
	assert_true(p.tutorial_done)
	assert_eq(p.runs_played, 0, "not a run played")
	assert_eq(p.renown, 0)
	assert_false(Tutorial.needed(p))
	assert_true(Tutorial.building(p), "the build tutorial is next")


func test_heart_one_counts_as_seen() -> void:
	var p := _new_player()
	TutorialFlow.heart_seen(p)
	assert_eq(Bond.hearts_seen(p, &"isolde"), 1)
	assert_eq(Bond.bond_of(p, &"isolde"), Bond.HEART_STEP)
	assert_eq(Bond.hearts_ready(p, &"isolde"), 0)


# ---------------------------------------------------------------- the build tutorial

func test_build_tutorial_in_order_then_40_renown_once() -> void:
	var p := _after_tutorial_run()
	Tips.profile_override = p
	assert_eq(Castle.level(p, &"barracks"), 0, "a bare keep")
	assert_eq(Castle.level(p, &"keep"), 1)
	assert_ne(Castle.why_not(p, &"walls"), "", "the Walls wait")
	assert_ne(Castle.why_not(p, &"bank"), "", "the Barracks come first")
	assert_false(Tutorial.build(p, &"bank"))
	assert_true(Tutorial.build(p, &"barracks"))
	assert_true(Tutorial.build(p, &"bank"))
	assert_eq(p.renown, 0)
	assert_true(Tutorial.build(p, &"training_field"))
	assert_true(p.castle_built)
	assert_eq(p.renown, Tutorial.BUILD_RENOWN)
	assert_eq(Castle.level(p, &"training_field"), 1)
	assert_true(Pacing.is_open(p, &"savings") and Pacing.is_open(p, &"drill"), "it taught Savings and Drill")
	assert_false(Pacing.is_open(p, &"muster"))
	Tutorial.finish_build(p)
	assert_eq(p.renown, Tutorial.BUILD_RENOWN, "paid once")
	assert_eq(Castle.why_not(p, &"walls"), "", "the 40 Renown builds the Walls")


func test_skip_builds_the_castle_and_pays() -> void:
	var p := _new_player()
	Tips.profile_override = p
	Tutorial.skip(p)
	assert_true(p.tutorial_done)
	assert_true(p.castle_built)
	assert_eq(p.renown, Tutorial.BUILD_RENOWN)
	for id: StringName in Tutorial.BUILD_ORDER:
		assert_eq(Castle.level(p, id), 1)
	assert_true(Tips.seen("build_start"), "the build tips aren't needed")


# ---------------------------------------------------------------- pacing

func _day_run(p: Profile, night: int, seed_: int = 9) -> RunState:
	var r := RunState.new(Game.content, seed_, &"isolde")
	r.use_castle(Castle.levels(p), p.castle_level)
	r.skip_first_night()
	r.night = night
	return r


func test_one_new_buy_a_day_two_a_run() -> void:
	var p := _after_tutorial_run()
	Tips.profile_override = p
	Tutorial.finish_build(p)
	p.buildings[&"walls"] = 1
	var r := _day_run(p, 1)
	assert_true(Pacing.is_open(p, &"upgrade_keep"))
	var first: String = Pacing.visit_day(p, r)
	assert_eq(first, "repair", "a building you built comes first")
	assert_eq(Pacing.visit_day(p, r), first, "the same day opens nothing more")
	r.night = 2
	var second: String = Pacing.visit_day(p, r)
	assert_ne(second, "")
	assert_ne(second, first)
	r.night = 3
	assert_eq(Pacing.visit_day(p, r), "", "two a run")
	var r2 := _day_run(p, 1, 10)
	assert_ne(Pacing.visit_day(p, r2), "", "the next run opens more")
	assert_true(Pacing.is_open(p, StringName(first)))


func test_pacing_is_off_for_unguided_profiles() -> void:
	var p := Profile.new()
	var r := _day_run(p, 1)
	assert_true(Pacing.is_open(p, &"loan"))
	assert_eq(Pacing.visit_day(p, r), "")


# ---------------------------------------------------------------- tips

func test_tip_text_follows_the_rules() -> void:
	assert_false(Tips.ids().is_empty())
	for id: String in Tips.ids():
		var t: String = Tips.text(id)
		assert_ne(t, "", id)
		assert_ne(Tips.title(id), "", id)
	for b: BuildingData in Castle.all():
		for bd: BuyData in b.buys:
			assert_ne(Tips.text("buy_" + String(bd.id)), "", "a tip for %s" % bd.id)
	for id: String in TutorialRun.LESSONS:
		assert_ne(Tips.text(id), "", "lesson %s has a tip" % id)
	assert_eq(Tips.line("banner", {"fight": 2, "fights": 6}), "First night, fight 2 of 6")


func test_tips_show_once_and_only_for_guided_players() -> void:
	var p := _new_player()
	Tips.profile_override = p
	assert_true(Tips.on())
	assert_true(Tips.would_show("bench"))
	Tips.mark("bench")
	assert_false(Tips.would_show("bench"), "once")
	assert_eq(Tips.seen_list().size(), 1)
	assert_eq(Tips.seen_list()[0][0], "The bench")
	Tips.profile_override = Profile.new()
	assert_false(Tips.on(), "no tips for profiles made in code")


func test_tip_layer_lights_its_target_and_closes_on_a_press() -> void:
	var p := _new_player()
	Tips.profile_override = p
	var host := Control.new()
	host.size = Vector2(1280, 800)
	add_child_autofree(host)
	var target := Control.new()
	target.position = Vector2(100, 100)
	target.size = Vector2(80, 40)
	host.add_child(target)
	assert_true(Tips.show(host, "reroll", target))
	await wait_process_frames(2)
	assert_true(Tips.showing())
	assert_true(Tips.seen("reroll"))
	var layer: TipLayer = Tips._layer
	assert_true(layer.hole.has_point(Vector2(140, 120)), "the target is lit")
	assert_false(Tips.show(host, "reroll", target), "never twice")
	layer._age = 1.0
	var ev := InputEventKey.new()
	ev.keycode = KEY_ENTER
	ev.pressed = true
	layer._press(ev)
	await wait_process_frames(2)
	assert_false(Tips.showing())


# ---------------------------------------------------------------- screens

func test_night_screen_teaches_the_first_lesson() -> void:
	var p := _new_player()
	Game.profile = p
	Game.run = TutorialRun.make(Game.content, 4)
	Game.night = Game.run.start_night()
	var scene: Control = (load("res://scenes/night.tscn") as PackedScene).instantiate()
	add_child_autofree(scene)
	await wait_process_frames(4)
	assert_true(Tips.showing(), "a tip is up")
	assert_true(Tips.seen("isolde"), "Isolde first")
	assert_true((scene.get("_banner") as NightBanner).line.begins_with("First night"), "the banner says so")
	var due: Array[Array] = NightTips.due(Game.night)
	assert_eq(due[0][0], "shop", "then the shop")
	Tips.clear()


func test_day_screen_hides_buys_that_open_later_and_shows_the_first_visit_tips() -> void:
	var p := _after_tutorial_run()
	Tutorial.finish_build(p)
	Game.profile = p
	Game.run = _day_run(p, 1)
	Game.run.gold = 80
	var scene: Control = (load("res://scenes/day.tscn") as PackedScene).instantiate()
	add_child_autofree(scene)
	await wait_process_frames(4)
	var shown: Array[String] = []
	for c: Node in (scene.get("_buys") as Control).get_children():
		if c.has_meta(&"buy_id") and not c.is_queued_for_deletion():
			shown.append(String(c.get_meta(&"buy_id")))
	for id: String in shown:
		assert_true(Pacing.is_open(p, StringName(id)), "%s is open" % id)
	assert_ne(str(scene.get("_opened")), "", "day 1 opens one new buy")
	assert_true(Tips.seen("day_buys"), "the first visit points at Ready to buy")
	Tips.clear()


func test_castle_grounds_run_the_build_tutorial() -> void:
	var p := _after_tutorial_run()
	Game.profile = p
	var scene: Control = (load("res://scenes/castle.tscn") as PackedScene).instantiate()
	add_child_autofree(scene)
	await wait_process_frames(4)
	assert_eq(scene.get("_sel"), &"barracks", "it opens on the Barracks")
	assert_true(Tips.seen("build_start"))
	assert_true((scene.get("_start") as WaxSeal).disabled, "run 1 waits for the castle")
	Tips.clear()
	scene.call("_raise", &"barracks")
	assert_eq(p.building_level(&"barracks"), 1)
	assert_eq(scene.get("_sel"), &"bank", "then the Bank")
	scene.call("_raise", &"bank")
	scene.call("_raise", &"training_field")
	assert_true(p.castle_built)
	assert_eq(p.renown, Tutorial.BUILD_RENOWN)
	assert_false((scene.get("_start") as WaxSeal).disabled)
	Tips.clear()


func test_tips_page_lists_the_tips_you_have_seen() -> void:
	var p := _new_player()
	Game.profile = p
	p.tips_seen = ["bench"]
	var scene: Control = (load("res://scenes/title.tscn") as PackedScene).instantiate()
	add_child_autofree(scene)
	await wait_process_frames(2)
	scene.call("_open_tips")
	await wait_process_frames(2)
	var found: bool = false
	for n: Node in scene.find_children("*", "RichTextLabel", true, false):
		if (n as RichTextLabel).text.contains(Tips.text("bench")):
			found = true
	assert_true(found, "the bench tip is on the Tips page")


func test_new_run_offers_the_tutorial_to_a_new_player() -> void:
	var p := _new_player()
	Game.profile = p
	var host := Control.new()
	add_child_autofree(host)
	assert_null(Game.ask_new_run(host))
	await wait_process_frames(1)
	var box: Node = host.find_child("TutorialOffer", true, false)
	assert_not_null(box, "the offer is up")
