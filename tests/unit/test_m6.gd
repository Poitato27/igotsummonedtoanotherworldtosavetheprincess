## M6: partner perks for the first 5 romance options and the Heart 5 rule (GDD §7).
extends GutTest

const K = preload("res://tests/fight_test_kit.gd")


func _day() -> DayContent:
	return load("res://data/day_content.tres")


func _opts(night: int, partner: StringName) -> NightOptions:
	var o := NightOptions.new()
	o.run_seed = 31
	o.night = night
	o.start_level = K.run1().config.base_start_level[night - 1]
	o.start_gold = 30
	o.partner = partner
	o.night_effect = NightOptions.NONE
	o.enemy_type = &"shieldwall"
	return o


func _won() -> FightResult:
	var r := FightResult.new()
	r.outcome = FightResult.Outcome.WIN
	return r


## A run with this partner at `points` bond, Heart 3 done.
func _run(partner: StringName, points: int) -> RunState:
	var p := Profile.new()
	p.runs_started = 3
	p.bonds[partner] = points
	p.heart3_done.append(partner)
	return RunState.start(K.run1(), _day(), p, partner, 77)


## A finished night with the boss fight won and `on_board` in it.
func _boss_night(night: int, partner: StringName, on_board: Array[StringName]) -> NightState:
	var ns := NightState.new(K.run1(), _opts(night, partner))
	ns.results.clear()
	ns.fight_boards.clear()
	for f: int in ns.fights:
		ns.results.append(_won())
		var ids := PackedStringArray()
		if f == ns.fights - 1:
			for id: StringName in on_board:
				ids.append(("*" if id == partner else "") + String(id))
		ns.fight_boards.append(ids)
	return ns


func test_every_first_five_option_has_2_perks_at_hearts_2_and_4() -> void:
	var dc: DayContent = _day()
	var cs: ContentSet = K.run1()
	var n: int = 0
	for u: UnitData in cs.romance_options():
		if not BondRules.uses_hearts(dc.config, u):
			continue
		var ps: Array[PartnerPerkData] = dc.perks_of(u.id)
		assert_eq(ps.size(), 2, "2 perks for %s" % u.id)
		assert_eq([ps[0].heart, ps[1].heart], [2, 4], "hearts 2 and 4 for %s" % u.id)
		for p: PartnerPerkData in ps:
			assert_ne(p.card_text(), p.display_name, "card text written for %s" % p.id)
			assert_true(p.card_text().length() <= 100, "short card text: %s" % p.id)
		n += 1
	assert_eq(n, 5, "options #1-#5 use hearts in M6")
	assert_eq(dc.perks.size(), 10, "all 10 perks in data (D43)")


func test_perks_reach_the_night() -> void:
	var dc: DayContent = _day()
	var cases: Dictionary = {
		&"midnight_oil": "perk_start_mana", &"paid_in_full": "perk_gold_per_win",
		&"bedside_manner": "perk_back_pm", &"show_off": "perk_front_pm",
		&"study_group": "perk_ally_pm", &"crew_rates": "perk_ally_pm", &"doctors_orders": "perk_ally_pm",
		&"hates_to_lose": "perk_guard_below_pm"}
	for id: StringName in cases:
		var perk: PartnerPerkData = dc.perk(id)
		assert_not_null(perk, String(id))
		var run: RunState = _run(perk.unit, 100)
		run.partner_perk = id
		var o: NightOptions = run.night_options()
		assert_gt(int(o.get(cases[id])), 0, "%s sets %s" % [id, cases[id]])
		var back: NightOptions = NightOptions.from_dict(o.to_dict())
		assert_eq(back.get(cases[id]), o.get(cases[id]), "%s survives the save" % id)


func test_midnight_oil_gives_mana_and_paid_in_full_gives_gold() -> void:
	var o := _opts(3, &"court_mage")
	o.perk_start_mana = 30
	var ns := NightState.new(K.run1(), o)
	var partner_mana: int = -1
	for p: UnitPlacement in ns.placements():
		if p.data.id == &"court_mage":
			partner_mana = p.start_mana
	assert_eq(partner_mana, 30)
	var o2 := _opts(3, &"merc_captain")
	o2.perk_gold_per_win = 1
	var ns2 := NightState.new(K.run1(), o2)
	var s: FightSetup = ns2.ready_up()
	if s == null:
		s = ns2.ready_up()
	var r := _won()
	r.outcome = FightResult.Outcome.WIN
	ns2.finish_fight(r)
	var perk_gold: int = 0
	for e: Array in ns2.gold_log:
		if e[0] == "partner perk":
			perk_gold += int(e[1])
	assert_eq(perk_gold, 1, "+1 gold for a win with Greta on the board")


func test_ally_perk_buffs_only_that_trait_and_only_with_her_on_board() -> void:
	var o := _opts(3, &"court_mage")
	o.perk_ally_trait = &"mage"
	o.perk_ally_stat = Stat.Kind.ABILITY_POWER
	o.perk_ally_pm = 150
	var ns := NightState.new(K.run1(), o)
	var cs: ContentSet = K.run1()
	var mage: UnitData = null
	var other: UnitData = null
	for u: UnitData in ns.tonight:
		if u.id == &"court_mage" or u.cost > 2:
			continue
		if mage == null and u.has_trait(&"mage"):
			mage = u
		elif other == null and not u.has_trait(&"mage"):
			other = u
	assert_not_null(mage)
	assert_not_null(other)
	for d: UnitData in [mage, other]:
		for h: int in range(Hex.PLAYER_FIRST_ROW * Hex.COLS, Hex.COUNT):
			if not ns.board.has(h):
				ns._put(ns._new_unit(d, 1), NightState.Zone.BOARD, h)
				break
	var got: Dictionary = {}
	for p: UnitPlacement in ns.placements():
		got[p.data.id] = p.bonus_pm[Stat.Kind.ABILITY_POWER] if not p.bonus_pm.is_empty() else 0
	assert_eq(got.get(mage.id, -1), 150, "the other Mage gets +15%")
	assert_eq(got.get(other.id, -1), 0, "not other traits")
	assert_eq(got.get(&"court_mage", -1), 0, "not Maren herself")
	assert_not_null(cs)


func test_heart5_needs_a_path_on_top_of_100_points() -> void:
	var dc: DayContent = _day()
	var cs: ContentSet = K.run1()
	var maren: UnitData = cs.unit_by_id(&"court_mage")
	assert_eq(BondRules.open_stage(dc.config, maren, 100, true, false), 4, "100 points alone stops at Heart 4")
	assert_eq(BondRules.open_stage(dc.config, maren, 100, true, true), 5)
	var run: RunState = _run(&"court_mage", 100)
	assert_eq(run.open_stage(maren), 4)


func test_heart5_path_1_night4_boss_with_her() -> void:
	var run: RunState = _run(&"court_mage", 100)
	run.night = 4
	var on: Array[StringName] = [&"court_mage"]
	run._check_heart5_bosses(_boss_night(4, &"court_mage", on))
	assert_true(run.heart5_done.has(&"court_mage"))
	assert_eq(run.open_stage(K.run1().unit_by_id(&"court_mage")), 5)
	var p := Profile.new()
	run.write_bonds(p)
	assert_true(p.heart5_done.has(&"court_mage"), "saved on the profile")
	var back: Profile = Profile.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	assert_true(back.heart5_done.has(&"court_mage"))


func test_heart5_path_2_three_boss_wins_and_only_after_heart_4() -> void:
	var early: RunState = _run(&"merc_captain", 70)   # Heart 3, not 4: doesn't count
	var on: Array[StringName] = [&"merc_captain", &"court_mage"]
	early._check_heart5_bosses(_boss_night(2, &"merc_captain", on))
	assert_eq(early.heart5_boss_wins.get(&"merc_captain", 0), 0, "counts only after Heart 4")
	var run: RunState = _run(&"merc_captain", 85)
	for i: int in 2:
		run._check_heart5_bosses(_boss_night(2, &"merc_captain", on))
	assert_eq(run.heart5_boss_wins.get(&"merc_captain", 0), 2)
	assert_false(run.heart5_done.has(&"merc_captain"))
	run._check_heart5_bosses(_boss_night(2, &"merc_captain", on))
	assert_true(run.heart5_done.has(&"merc_captain"), "3 boss wins with her")
	assert_false(run.heart5_done.has(&"court_mage"), "Maren has no Heart 3 here")
	var back: RunState = RunState.from_dict(K.run1(), _day(), JSON.parse_string(JSON.stringify(run.to_dict())))
	assert_eq(back.heart5_boss_wins.get(&"merc_captain", 0), 3, "saved in the run")


func test_heart5_path_3_two_runs_to_night_4_as_partner() -> void:
	var p := Profile.new()
	p.runs_started = 3
	p.bonds[&"royal_physician"] = 90
	p.heart3_done.append(&"royal_physician")
	for k: int in 2:
		var run: RunState = RunState.start(K.run1(), _day(), p, &"royal_physician", 100 + k)
		run.night = 3
		run._check_heart5_partner_run()
		run.write_bonds(p)
	assert_eq(p.heart5_partner_runs.get(&"royal_physician", 0), 2)
	assert_true(p.heart5_done.has(&"royal_physician"))


func test_heart5_text_on_the_run_end_more_page() -> void:
	var run: RunState = _run(&"flame_spellblade", 90)
	var p: UnitData = K.run1().unit_by_id(&"flame_spellblade")
	assert_string_contains(DayScreen.heart5_text(run, p), "0/3 boss wins")
	run.heart5_done.append(p.id)
	assert_eq(DayScreen.heart5_text(run, p), "")


func test_outfit_opens_at_step_2_and_saves() -> void:
	var dc: DayContent = _day()
	var cs: ContentSet = K.run1()
	var u: UnitData = null
	for x: UnitData in cs.units:
		if not x.is_romance():
			u = x
			break
	var p := Profile.new()
	p.bonds[u.id] = 10
	assert_false(Gallery.set_outfit(p, dc.config, u, 1), "locked before Step 2")
	assert_eq(p.outfit(u.id), 0)
	p.bonds[u.id] = 20
	assert_true(Gallery.set_outfit(p, dc.config, u, 1))
	assert_eq(UnitModel.outfits.get(u.id, 0), 1, "the board shows it")
	var back: Profile = Profile.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	assert_eq(back.outfit(u.id), 1)
	assert_false(Gallery.set_outfit(p, dc.config, cs.unit_by_id(&"court_mage"), 1), "romance options get scenes, not outfits")
	Gallery.set_outfit(p, dc.config, u, 0)
	assert_eq(UnitModel.outfits.get(u.id, 0), 0)


func test_gallery_about_page_reads_the_roster() -> void:
	var t: String = Gallery.about_text(K.run1().unit_by_id(&"royal_physician"))
	assert_string_contains(t, "Elodie Marsh")
	assert_string_contains(t, "Age 31")


func test_content_pack_and_adult_setting() -> void:
	ContentPack.force = -1
	assert_false(ContentPack.installed(), "the base game has no pack")
	var s := Settings.new()
	assert_false(s.adult_content, "off by default")
	s.adult_content = true
	assert_false(ContentPack.adult_on(s), "no pack: never on")
	ContentPack.force = 1
	assert_true(ContentPack.adult_on(s))
	ContentPack.force = -1
	# A saved 'on' without the 18+ confirm loads as off.
	var path: String = "user://test_m6_settings.cfg"
	s.adult_content = true
	s.adult_confirmed = false
	s.save_file(path)
	var back := Settings.new()
	back.load_file(path)
	assert_false(back.adult_content)
	s.adult_confirmed = true
	s.save_file(path)
	back.load_file(path)
	assert_true(back.adult_content)
	DirAccess.remove_absolute(path)
	# The base game's chat table never holds explicit text: the adult column is a placeholder only.
	for row: Dictionary in WritingTable.rows("chats.csv"):
		var a: String = str(row.get("scene_adult", ""))
		assert_true(a == "" or a.begins_with("[ADULT SCENE"), "placeholder only: %s" % row.get("key", ""))


func test_lord_malgrave_speaks_before_bosses_and_taunts_after_a_heart_3() -> void:
	var o := _opts(2, &"court_mage")
	o.leader_taunt = &"merc_captain"
	var ns := NightState.new(K.run1(), o)
	while ns.fight < ns.fights:
		ns.fight += 1
	var lines: PackedStringArray = NightScreen.leader_lines(ns)
	assert_eq(lines.size(), 2, "boss line + taunt")
	for k: String in ["boss_ram", "boss_hunter", "boss_final"]:
		assert_ne(LeaderLines.text(k), "", k)
	# The run queues a taunt when a Heart 3 opens, and hands it to the next boss night.
	var run: RunState = _run(&"court_mage", 0)
	run.leader_taunts.append(&"court_mage")
	run.night = 3
	assert_eq(run.night_options().leader_taunt, &"", "night 3 has no boss")
	run.night = 4
	assert_eq(run.night_options().leader_taunt, &"court_mage")
	var back: RunState = RunState.from_dict(K.run1(), _day(), JSON.parse_string(JSON.stringify(run.to_dict())))
	assert_eq(back.leader_taunts, [&"court_mage"] as Array[StringName])
	assert_eq(Audio.voice_path("ENEMY_LEADER", "boss_final"), "res://audio/vo/enemy_leader/boss_final.ogg")
