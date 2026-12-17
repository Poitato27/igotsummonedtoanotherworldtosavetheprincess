## M6 part 2: her signature ask (template 6), her own ask words, the why line and her advice (GDD §4, §7).
extends GutTest

const K = preload("res://tests/fight_test_kit.gd")

var cs: ContentSet


func before_all() -> void:
	cs = K.run1()


func _night(partner: StringName, enemy: StringName = &"shieldwall") -> NightState:
	var o: NightOptions = NightOptions.setup(0)
	o.run_seed = 99
	o.partner = partner
	o.night_effect = NightOptions.NONE
	o.enemy_type = enemy
	return NightState.new(cs, o)


func test_her_own_ask_words() -> void:
	var p: UnitData = cs.unit_by_id(&"court_mage")
	assert_eq(AskRules.text(AskRules.Ask.ROW, p), "win with me in the back row")
	assert_eq(AskRules.text(AskRules.Ask.SIGNATURE, p), "win a fight where I cast my spell twice")
	assert_ne(AskRules.done_line(AskRules.Ask.ROW, p), "")


func test_signature_rolls_only_from_night_3_once() -> void:
	var p: UnitData = cs.unit_by_id(&"knight_commander")
	for s: int in 200:
		assert_ne(AskRules.roll(s, 2, [], p, cs.units), AskRules.Ask.SIGNATURE, "never before night 3")
	var seen: bool = false
	for s: int in 200:
		if AskRules.roll(s, 3, [], p, cs.units) == AskRules.Ask.SIGNATURE:
			seen = true
		assert_ne(AskRules.roll(s, 4, [AskRules.Ask.SIGNATURE] as Array[int], p, cs.units), AskRules.Ask.SIGNATURE, "once a run")
	assert_true(seen, "it can roll on night 3")


func test_signature_checks() -> void:
	var r := FightResult.new()
	r.outcome = FightResult.Outcome.WIN
	r.ticks = 30 * 20
	var u := func(id: String) -> UnitData: return cs.unit_by_id(StringName(id))
	assert_true(AskRules.signature_done(u.call("knight_commander"), r, 20))
	r.back_row_hit = true
	assert_false(AskRules.signature_done(u.call("knight_commander"), r, 20))
	assert_false(AskRules.signature_done(u.call("court_mage"), r, 20))
	r.partner_casts = 2
	assert_true(AskRules.signature_done(u.call("court_mage"), r, 20))
	r.partner_last_kill = true
	assert_true(AskRules.signature_done(u.call("merc_captain"), r, 20))
	assert_true(AskRules.signature_done(u.call("royal_physician"), r, 20))
	r.units_lost = 1
	assert_false(AskRules.signature_done(u.call("royal_physician"), r, 20))
	r.partner_kills = 3
	assert_true(AskRules.signature_done(u.call("flame_spellblade"), r, 20))
	r.partner_alive = true
	assert_true(AskRules.signature_done(u.call("gate_warden"), r, 20))
	r.partner_took_damage = true
	assert_false(AskRules.signature_done(u.call("gate_warden"), r, 20))
	assert_false(AskRules.signature_done(u.call("wildfire_scout"), r, 20))
	r.ticks = 18 * 20
	assert_true(AskRules.signature_done(u.call("wildfire_scout"), r, 20))
	r.partner_hp_pm = 500
	assert_false(AskRules.signature_done(u.call("winter_duchess"), r, 20), "above half, not at half")
	r.partner_hp_pm = 501
	assert_true(AskRules.signature_done(u.call("winter_duchess"), r, 20))


func test_fight_counts_her_stats() -> void:
	var ns: NightState = _night(&"court_mage")
	var setup: FightSetup = ns.ready_up()
	var sim := CombatSim.new(setup)
	var res: FightResult = sim.run()
	assert_true(res.player_damage == 0 or res.top_player_pm > 0, "someone did the most damage")
	assert_true(res.units_lost >= 0)
	if res.won():
		assert_ne(WhyLine.line(_with(ns, res), true).get("text", ""), "")


func _with(ns: NightState, r: FightResult) -> NightState:
	ns.last_result = r
	ns.results.append(r)
	return ns


func test_loss_advice_first_match() -> void:
	var ns: NightState = _night(&"knight_commander")
	var r := FightResult.new()
	r.outcome = FightResult.Outcome.LOSS_WIPED
	_with(ns, r)
	# Isolde is on the field (partner placed by the night); move every unit off the front row.
	var line: Dictionary = WhyLine.line(ns, true)
	assert_eq(line["who"], "Isolde")
	assert_ne(line["text"], "")
	var off: Dictionary = WhyLine.line(ns, false)
	assert_eq(off["who"], "", "advice off: the rule line")
	assert_ne(off["text"], "")


func test_win_line_names_top_damage() -> void:
	var ns: NightState = _night(&"knight_commander")
	var r := FightResult.new()
	r.outcome = FightResult.Outcome.WIN
	r.top_player_unit = &"knight_commander"
	r.top_player_pm = 384
	_with(ns, r)
	assert_eq(WhyLine.line(ns, true)["text"], "Isolde did 38% of your damage.")


func test_rule_two_first_fall() -> void:
	var ns: NightState = _night(&"knight_commander", &"engineers")
	var r := FightResult.new()
	r.outcome = FightResult.Outcome.LOSS_WIPED
	r.units_lost = 1
	r.first_fall_tick = 40
	r.first_fall_unit = &"knight_commander"
	_with(ns, r)
	assert_eq(WhyLine.rule_line(ns), "Isolde fell first. Your front line was too thin.")
