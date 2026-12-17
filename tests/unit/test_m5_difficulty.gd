## GDD §6 difficulty (M5 part 4): Easy and levels 1-5, what opens them, the best win per partner.
extends GutTest

var cs: ContentSet = preload("res://data/run1_content.tres")
var dc: DayContent = preload("res://data/day_content.tres")
var meta: MetaContent = preload("res://data/meta/meta_content.tres")


func before_each() -> void:
	RunFlow.saving = false
	RunFlow.run = null
	RunFlow.day = null
	RunFlow.profile = null


func _run(level: int, easy: bool = false, run_number: int = 4) -> RunState:
	var p := Profile.new()
	p.runs_started = run_number - 1
	var r: RunState = RunState.start(cs, dc, p, &"knight_commander", 4242)
	MetaRules.set_difficulty(meta, r, level, easy)
	return r


func test_castle_health() -> void:
	assert_eq(_run(0).castle_max, 40)
	assert_eq(_run(1).castle_max, 40)
	assert_eq(_run(2).castle_max, 25, "Level 2: -15 from your max")
	assert_eq(_run(2).castle_health, 25)
	assert_eq(_run(5).castle_max, 25, "levels keep the rules below them")
	# Level 2 takes 15 off your real max, so Walls still count.
	var p := Profile.new()
	p.runs_started = 3
	var w: RunState = RunState.start(cs, dc, p, &"knight_commander", 4242)
	w.set_castle_works(meta, MetaRules.all_works(meta))
	MetaRules.set_difficulty(meta, w, 2, false)
	assert_eq(w.castle_max, 40 + 10 - 15)
	assert_eq(_run(3, true).castle_max, 80, "Easy = Story: castle +40")
	assert_eq(_run(3, true).difficulty, 0, "Easy can't mix with levels")
	# Fortified on top.
	var r: RunState = _run(2)
	r.set_starting_perk(meta.starting_perk(&"fortified"))
	assert_eq(r.castle_max, 35)


func test_night_rules_by_level() -> void:
	var o0: NightOptions = _run(0).night_options()
	assert_eq(o0.difficulty_pm, 1000)
	assert_eq(o0.enemy_health_pm, 0)
	assert_eq(o0.reroll_price, 0)
	var o1: NightOptions = _run(1).night_options()
	assert_eq(o1.difficulty_pm, 1100, "night 1: x1.1")
	var r1: RunState = _run(1)
	r1.night = 2
	assert_eq(r1.night_options().difficulty_pm, 1150, "nights 2-3: x1.15")
	var o3: NightOptions = _run(3).night_options()
	assert_eq(o3.reroll_price, 3, "Level 3: Reroll 3")
	assert_eq(o3.enemy_health_pm, 0)
	var o4: NightOptions = _run(4).night_options()
	assert_eq(o4.difficulty_pm, 1232, "Level 4: x1.12 on top of x1.1")
	var o5: NightOptions = _run(5).night_options()
	assert_false(o5.final_retry, "no retry on the final boss")
	assert_eq(o5.enemy_health_pm, 50, "Level 5: enemy health +5%")


func test_level_1_makes_enemies_stronger() -> void:
	var r0: RunState = _run(0)
	var r1: RunState = _run(1)
	r0.night = 3
	r1.night = 3
	var n0 := NightState.new(cs, r0.night_options())
	var n1 := NightState.new(cs, r1.night_options())
	var c0: int = 0
	var c1: int = 0
	for f: int in n0.waves.size():
		for pl: UnitPlacement in n0.waves[f]:
			c0 += pl.data.cost * (3 ** (pl.star - 1))
		for pl: UnitPlacement in n1.waves[f]:
			c1 += pl.data.cost * (3 ** (pl.star - 1))
	assert_gt(c1, c0, "bigger budget")


func test_level_5_enemy_health() -> void:
	var r: RunState = _run(5)
	r.night = 2
	var ns := NightState.new(cs, r.night_options())
	var setup: FightSetup = ns.ready_up()
	if setup == null:
		setup = ns.ready_up()
	var sim_a := CombatSim.new(setup)
	setup.enemy_health_pm = 0
	var sim_b := CombatSim.new(setup)
	var a: CombatUnit = sim_a.units.filter(func(u: CombatUnit) -> bool: return u.side == CombatUnit.Team.ENEMY)[0]
	var b: CombatUnit = sim_b.units.filter(func(u: CombatUnit) -> bool: return u.side == CombatUnit.Team.ENEMY)[0]
	assert_eq(a.max_hp, FixedMath.apply_pm(b.max_hp, 1050), "+5%")


func test_level_2_heal_costs_more() -> void:
	var r: RunState = _run(2)
	assert_eq(r.heal_prices(), PackedInt32Array([7, 10]))
	assert_eq(_run(1).heal_prices(), PackedInt32Array([5, 8]))


func test_what_is_open() -> void:
	var p := Profile.new()
	assert_eq(MetaRules.max_open_difficulty(meta, p), 0, "no win yet")
	p.runs_won = 1
	assert_eq(MetaRules.max_open_difficulty(meta, p), 0, "an Easy win opens nothing")
	p.best_difficulty[&"merc_captain"] = 0
	assert_eq(MetaRules.max_open_difficulty(meta, p), 1, "first Normal win opens level 1")
	p.best_difficulty[&"court_mage"] = 2
	assert_eq(MetaRules.max_open_difficulty(meta, p), 3, "beat 2 -> 3 open")
	p.best_difficulty[&"knight_commander"] = 5
	assert_eq(MetaRules.max_open_difficulty(meta, p), 5, "max 5")


func test_per_partner_climb() -> void:
	var p := Profile.new()
	assert_eq(MetaRules.max_open_difficulty(meta, p, &"knight_commander"), 0, "no win yet: Normal only")
	p.best_difficulty[&"knight_commander"] = 0
	assert_eq(MetaRules.max_open_difficulty(meta, p, &"knight_commander"), 1, "her first Normal win opens Level 1 with her")
	assert_eq(MetaRules.max_open_difficulty(meta, p, &"court_mage"), 0, "not with someone else")
	p.best_difficulty[&"knight_commander"] = 4
	assert_eq(MetaRules.max_open_difficulty(meta, p, &"knight_commander"), 5)
	assert_eq(MetaRules.max_open_difficulty(meta, p, &"court_mage"), 2, "a new partner: up to 2 below your best")
	p.best_difficulty[&"court_mage"] = 2
	assert_eq(MetaRules.max_open_difficulty(meta, p, &"court_mage"), 3, "her own climb")
	assert_eq(MetaRules.climb_line(meta, p, &"court_mage"), "Best: Level 2 · Next: Reroll ◉%d" % meta.l3_reroll_price)
	assert_eq(MetaRules.climb_line(meta, Profile.new(), &"court_mage"), "Best: none yet · Next: Normal")


func test_bare_win_mark() -> void:
	var p := Profile.new()
	var r: RunState = _run(1)
	r.won = true
	r.bare = true
	MetaRules.record_win(p, r)
	assert_true(p.bare_wins.has("knight_commander:1"), "Castle Works off: Bare mark")
	var p2: Profile = Profile.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	assert_true(p2.bare_wins.has("knight_commander:1"), "saved")


func test_best_win_per_partner_and_points() -> void:
	var p := Profile.new()
	var r: RunState = _run(2)
	r.won = true
	MetaRules.record_win(p, r)
	assert_eq(p.best_difficulty[&"knight_commander"], 2)
	var r2: RunState = _run(1)
	r2.won = true
	MetaRules.record_win(p, r2)
	assert_eq(p.best_difficulty[&"knight_commander"], 2, "keeps the highest")
	var e: RunState = _run(0, true)
	e.won = true
	var p2 := Profile.new()
	MetaRules.record_win(p2, e)
	assert_false(p2.best_difficulty.has(&"knight_commander"), "Easy doesn't count")
	var q: Profile = Profile.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	assert_eq(q.best_difficulty[&"knight_commander"], 2)
	assert_eq(Gallery.best_text(2), "Best win: Level 2")
	assert_eq(Gallery.best_text(0), "Best win: Normal")


func test_run_flow_caps_level_and_saves_it() -> void:
	RunFlow.new_run(&"knight_commander", false, 777, &"", 3)
	assert_eq(RunFlow.run.difficulty, 0, "no win yet: level 3 is not open")
	RunFlow.new_run(&"knight_commander", false, 778, &"", 0, true)
	assert_true(RunFlow.run.easy, "Easy = the Story Assist preset")
	assert_eq(RunFlow.run.castle_max, 80, "Story: castle +40")
	var r2: RunState = RunState.from_dict(cs, dc, JSON.parse_string(JSON.stringify(RunFlow.run.to_dict())))
	assert_true(r2.easy)
	assert_eq(r2.castle_max, 80)
	assert_eq(r2.assist_enemy_pm, 700)


func test_menu_help_lines() -> void:
	var menu: GDScript = load("res://scenes/menus/start_menu.gd")
	for i: int in 7:
		var t: String = menu.difficulty_help(i, 5)
		assert_ne(t, "")
		assert_lte(t.length(), 80)


func test_full_run_sim_takes_a_level() -> void:
	var r: Dictionary = RunSim.play_full_run(cs, dc, Bot.Kind.B2, 31, 3, 0, &"", 0, 5)
	assert_gt(int(r["nights"]), 0)
	assert_lte(int(r["castle"]), 25, "level 5 starts at 25 castle health")


# ---------------------------------------------------------------- G3 part 4: Assist

func test_assist_sets_castle_enemies_and_normal() -> void:
	var r: RunState = _run(3)
	var max0: int = r.castle_max + meta.l2_castle_less
	r.castle_max = max0
	r.castle_health = max0
	r.set_assist(20, 850, RunState.Retry.OFF)
	assert_true(r.assisted())
	assert_true(r.easy, "points x1.0, no Best win")
	assert_eq(r.difficulty, 0, "Assist can't mix with levels")
	assert_eq(r.castle_max, max0 + 20)
	r.night = 2
	var o: NightOptions = r.night_options()
	var plain: RunState = _run(0)
	plain.night = 2
	assert_eq(o.difficulty_pm, FixedMath.apply_pm_round(plain.night_options().difficulty_pm, 850), "enemy 85%")
	r.set_assist(40, 1000, RunState.Retry.OFF)
	assert_eq(r.castle_max, max0 + 40, "changing Assist moves the castle by the difference")


func test_assist_retry_plays_the_night_again() -> void:
	var r: RunState = _run(0)
	r.set_assist(0, 1000, RunState.Retry.ONCE)
	r.night = 2
	r.phase = RunState.Phase.NIGHT
	r.gold = 17
	r.night_opts = r.night_options().to_dict()
	r.keep_dawn_save()
	assert_true(r.can_retry_night())
	r.gold = 0
	r.castle_health = 0
	var back: RunState = r.retry_night()
	assert_eq(back.gold, 17, "gold as at the night's start")
	assert_eq(back.night, 2)
	assert_true(back.night_retried)
	assert_false(back.can_retry_night(), "Once: only one retry a run")
	back.set_assist(0, 1000, RunState.Retry.EVERY_NIGHT)
	assert_true(back.can_retry_night(), "Every night")


func test_story_sim_runs_with_retries() -> void:
	var r: Dictionary = RunSim.play_full_run(cs, dc, Bot.Kind.B1, 31, 1, -1, &"knight_commander", 0, 0, true)
	assert_true(r.has("won_run"))
