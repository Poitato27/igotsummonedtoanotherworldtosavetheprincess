## Small boons (GDD section 6, "Boons"; fix R1-RULES-T21): a pick of 3 small boons after nights 2 and 7,
## the first tied to a trait on your board. Each small boon works through the shared boon hooks, and the
## pick is saved.
extends GutTest

const TEST_PATH := "user://test_small_boons.json"


func after_each() -> void:
	RunSave.delete(TEST_PATH)


func _content() -> ContentSet:
	return FightKit.content()


func _small() -> Array[BoonData]:
	var out: Array[BoonData] = []
	for b: BoonData in BoonSet.default().boons:
		if b.small:
			out.append(b)
	return out


func _reload(run: RunState) -> RunState:
	RunSave.save(run, TEST_PATH)
	return RunSave.load_run(_content(), TEST_PATH)


## Wins the last fight of night n, which ends the night.
func _end_night(run: RunState, n: int) -> void:
	run.night = n
	var ns: NightState = run.start_night()
	ns.fight = ns.fights()
	var r := FightResult.new()
	r.outcome = FightResult.Outcome.WIN
	ns.finish_fight(r)


func _unit_with(trait_id: StringName) -> UnitData:
	for u: UnitData in _content().units:
		if u.has_trait(trait_id) and u.cost <= 3 and not u.is_enemy:
			return u
	return null


## A unit the boon helps (any unit for boons that aren't about units).
func _unit_for(b: BoonData) -> UnitData:
	for u: UnitData in _content().units:
		if u.cost <= 3 and b.helps(u) and not u.is_enemy:
			return u
	for u: UnitData in _content().units:
		if b.helps(u):
			return u
	return null


# ---------------------------------------------------------------- the set

func test_twelve_small_boons_with_one_for_every_trait() -> void:
	var small: Array[BoonData] = _small()
	assert_eq(small.size(), 12)
	var tied: Dictionary = {}
	for b: BoonData in small:
		assert_ne(b.text, "")
		assert_ne(b.display_name, "")
		if b.who == BoonData.Who.TRAIT:
			tied[b.trait_id] = true
	for t: TraitData in _content().traits:
		assert_true(tied.has(t.id), "a small boon for %s" % t.id)


func test_small_boons_are_weaker_than_the_big_ones() -> void:
	var big_stat: Dictionary = {}
	var big := {"mana": 0, "gold_now": 0, "per_win": 0, "per_loss": 0, "castle": 0}
	for b: BoonData in BoonSet.default().boons:
		if b.small:
			continue
		big_stat[b.stat] = maxi(int(big_stat.get(b.stat, 0)), b.stat_pm)
		big["mana"] = maxi(big["mana"], b.start_mana)
		big["gold_now"] = maxi(big["gold_now"], b.gold_now)
		big["per_win"] = maxi(big["per_win"], b.gold_per_win)
		big["per_loss"] = maxi(big["per_loss"], b.gold_per_loss)
		big["castle"] = maxi(big["castle"], b.castle_max)
	for b: BoonData in _small():
		if b.stat != Stat.Kind.NONE and big_stat.has(b.stat):
			# Never more than the big one, and the same size only when it helps fewer units.
			assert_lte(b.stat_pm, int(big_stat[b.stat]), "%s is not bigger than the big %s boon" % [b.id, Stat.name_of(b.stat)])
			assert_true(b.stat_pm < int(big_stat[b.stat]) or b.who != BoonData.Who.ALL, String(b.id))
		assert_lte(b.start_mana, big["mana"] / 2, b.id)
		assert_lt(b.gold_now, big["gold_now"], b.id)
		assert_lt(b.gold_per_loss, big["per_loss"] if b.gold_per_loss > 0 else 1, b.id)
		assert_lt(b.castle_max, big["castle"], b.id)
		assert_eq(b.gold_per_win, 0, b.id)
		assert_eq(b.revive_first_pm, 0, b.id)


# ---------------------------------------------------------------- when the pick comes

func test_small_pick_after_nights_2_and_7_only() -> void:
	for n: int in range(1, 10):
		var run := RunState.new(_content(), 21, &"isolde")
		_end_night(run, n)
		assert_false(run.is_over(), "night %d" % n)
		assert_eq(run.night, n + 1)
		assert_eq(run.boon_pick_is_small(), n == 2 or n == 7, "small pick after night %d" % n)
		assert_eq(run.boon_pending, n == 2 or n == 5 or n == 7, "a pick after night %d" % n)


func test_night_5_boss_pick_is_still_the_big_one() -> void:
	var run := RunState.new(_content(), 21, &"isolde")
	_end_night(run, 5)
	assert_true(run.boon_pending)
	assert_false(run.boon_pick_is_small())
	for b: BoonData in run.boon_choices():
		assert_false(b.small, "the boss offers only big boons")


func test_blessing_never_offers_a_small_boon() -> void:
	var run := RunState.new(_content(), 4, &"isolde")
	for b: BoonData in run.boon_choices(12, 100):
		assert_false(b.small)


func test_lost_run_on_night_2_gives_no_pick() -> void:
	var run := RunState.new(_content(), 21, &"isolde")
	run.night = 2
	var ns: NightState = run.start_night()
	ns.fight = ns.fights()
	run.castle_health = 1
	var r := FightResult.new()
	r.outcome = FightResult.Outcome.LOSS_WIPED
	r.threat_alive = 50
	ns.finish_fight(r)
	assert_true(run.is_over())
	assert_false(run.boon_pending)


func test_flow_goes_to_the_pick_before_the_day() -> void:
	var keep: RunState = Game.run
	var run := RunState.new(_content(), 21, &"isolde")
	_end_night(run, 2)
	Game.run = run
	assert_eq(Game.route(Game.DAY), Game.BOON)
	assert_eq(Game.continue_line(), "Night 2: pick your boon")
	Game.run = keep


# ---------------------------------------------------------------- the 3 choices

func test_three_small_choices_with_one_tied_to_your_board() -> void:
	for t: TraitData in _content().traits:
		var run := RunState.new(_content(), 33, &"isolde")
		var u: UnitData = _unit_with(t.id)
		assert_not_null(u, String(t.id))
		run.board = {Hex.index(Vector2i(3, 5)): OwnedUnit.new(u, 1, 1)}
		_end_night(run, 2)
		var c: Array[BoonData] = run.boon_choices()
		assert_eq(c.size(), 3)
		assert_ne(c[0], c[1])
		assert_ne(c[1], c[2])
		assert_ne(c[0], c[2])
		for b: BoonData in c:
			assert_true(b.small)
		assert_eq(c[0].who, BoonData.Who.TRAIT)
		assert_true(u.has_trait(c[0].trait_id), "the first choice helps a trait you have (%s)" % t.id)
		assert_eq(run.boon_choices(), c, "same run, same 3")


func test_empty_board_still_gets_three_small_choices() -> void:
	var run := RunState.new(_content(), 33, &"isolde")
	run.board = {}
	_end_night(run, 7)
	var c: Array[BoonData] = run.boon_choices()
	assert_eq(c.size(), 3)
	for b: BoonData in c:
		assert_true(b.small)


func test_second_pick_skips_the_one_you_have() -> void:
	var run := RunState.new(_content(), 33, &"isolde")
	_end_night(run, 2)
	var first: StringName = run.boon_choices()[0].id
	assert_true(run.add_boon(first))
	assert_false(run.boon_pending)
	_end_night(run, 7)
	assert_true(run.boon_pick_is_small())
	for b: BoonData in run.boon_choices():
		assert_ne(b.id, first)


# ---------------------------------------------------------------- each effect

func test_each_small_boon_works() -> void:
	for b: BoonData in _small():
		var run := RunState.new(_content(), 8, &"isolde")
		var u: UnitData = _unit_for(b)
		assert_not_null(u, String(b.id))
		run.board = {Hex.index(Vector2i(3, 5)): OwnedUnit.new(u, 1, 1)}
		run.castle_health = 20
		var gold: int = run.gold
		var cmax: int = run.castle_max
		var ns: NightState = run.start_night()
		var before: UnitPlacement = ns.start_fight().player[0]
		var lose: int = ns.gold_if_lose()
		var win: int = ns.gold_if_win()
		gold = run.gold
		assert_true(run.add_boon(b.id), String(b.id))
		assert_eq(run.gold, gold + b.gold_now, "%s gold now" % b.id)
		assert_eq(run.castle_max, cmax + b.castle_max, "%s castle" % b.id)
		assert_eq(run.castle_health, 20 + b.castle_max, "%s castle health" % b.id)
		assert_eq(ns.gold_if_lose(), lose + b.gold_per_loss, "%s gold for a loss" % b.id)
		assert_eq(ns.gold_if_win(), win + b.gold_per_win, "%s gold for a win" % b.id)
		var p: UnitPlacement = ns.start_fight().player[0]
		assert_eq(p.start_mana, before.start_mana + b.start_mana, "%s mana" % b.id)
		if b.stat != Stat.Kind.NONE:
			assert_eq(p.bonus(b.stat), before.bonus(b.stat) + b.stat_pm, "%s %s" % [b.id, Stat.name_of(b.stat)])
		var any: bool = b.gold_now > 0 or b.castle_max > 0 or b.gold_per_loss > 0 or b.start_mana > 0 or b.stat_pm > 0
		assert_true(any, "%s does something" % b.id)


func test_trait_boon_skips_units_without_the_trait() -> void:
	var b: BoonData = BoonSet.default().by_id(&"squires_shield")
	var other: UnitData = null
	for u: UnitData in _content().units:
		if not u.has_trait(&"knight") and not u.is_enemy:
			other = u
			break
	var run := RunState.new(_content(), 8, &"isolde")
	run.board = {Hex.index(Vector2i(3, 5)): OwnedUnit.new(other, 1, 1)}
	var ns: NightState = run.start_night()
	var before: int = ns.start_fight().player[0].bonus(Stat.Kind.ARMOR)
	run.add_boon(b.id)
	assert_eq(ns.start_fight().player[0].bonus(Stat.Kind.ARMOR), before)


func test_a_stat_boon_changes_the_fight() -> void:
	var me: Array[UnitPlacement] = [FightKit.place(&"hilde", 3, 5, 1), FightKit.place(&"roland", 4, 5, 1)]
	var foes: Array[UnitPlacement] = [FightKit.place(&"magda", 3, 2, 1), FightKit.place(&"hilde", 4, 2, 1)]
	var plain: FightResult = CombatSim.new(FightKit.setup(me, foes, 5)).run()
	var me2: Array[UnitPlacement] = [FightKit.place(&"hilde", 3, 5, 1), FightKit.place(&"roland", 4, 5, 1)]
	var foes2: Array[UnitPlacement] = [FightKit.place(&"magda", 3, 2, 1), FightKit.place(&"hilde", 4, 2, 1)]
	for p: UnitPlacement in me2:
		BoonSet.default().by_id(&"whetstone").apply(p)
		BoonSet.default().by_id(&"new_boots").apply(p)
	var boosted: FightResult = CombatSim.new(FightKit.setup(me2, foes2, 5)).run()
	assert_true(boosted.ticks != plain.ticks or boosted.units_lost != plain.units_lost or boosted.outcome != plain.outcome,
			"the boon reaches the fight sim")


# ---------------------------------------------------------------- saving

func test_small_pick_and_small_boons_are_saved() -> void:
	var run := RunState.new(_content(), 33, &"isolde")
	run.board = {Hex.index(Vector2i(3, 5)): OwnedUnit.new(_unit_with(&"knight"), 1, 1)}
	_end_night(run, 2)
	var c: Array[BoonData] = run.boon_choices()
	var loaded: RunState = _reload(run)
	assert_true(loaded.boon_pending, "the pick is saved")
	assert_true(loaded.boon_pick_is_small(), "still the small pick")
	assert_eq(loaded.boon_from_night, 2)
	assert_eq(loaded.boon_choices(), c, "same 3 after Continue")
	assert_true(loaded.add_boon(c[0].id))
	assert_eq(loaded.log_entry_for(2)["boon"], c[0].display_name, "the pick goes on night 2's log line")
	var again: RunState = _reload(loaded)
	assert_false(again.boon_pending)
	assert_eq(again.boons, [c[0].id] as Array[StringName], "small boons are kept")
	assert_eq(again.boon_list()[0], c[0])


# ---------------------------------------------------------------- the screen

func test_small_pick_screen_builds() -> void:
	var keep: RunState = Game.run
	var run := RunState.new(Game.content, 3, &"isolde")
	_end_night(run, 2)
	Game.run = run
	var scene: Node = (load("res://scenes/boon.tscn") as PackedScene).instantiate()
	add_child_autofree(scene)
	await wait_process_frames(3)
	var cards: int = 0
	var title: bool = false
	for n: Node in scene.find_children("*", "", true, false):
		if n is PeriodButton:
			cards += 1
		if n is Label and (n as Label).text == "Pick a small boon":
			title = true
	assert_eq(cards, 3)
	assert_true(title, "the screen says it's a small boon")
	Game.run = keep
