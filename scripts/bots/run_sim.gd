## Headless run sim (GDD §8c, M2b): a bot plays nights through NightState, the same actions a player
## uses, so every sim night is also a valid save (options + input log) that replays exactly.
##
## A run (M2b, nights only): nights 1-4 in a row, start levels 3/4/5/5 from the config. Castle health,
## gold and the used Midnight Bonus / Night Effect lists carry from night to night. Night 1 starts with
## the config's start gold; every next night starts with the gold left + night pay. Days come in M3,
## so no gold is spent between nights yet. The partner is a random romance option per run.
class_name RunSim
extends RefCounted

## Stream id for the sim's own choices (partner, targets), apart from the game's streams.
const SIM_STREAM: int = 901


## One night with a bot. Returns the finished NightState (is_over() is true).
static func play_night(cs: ContentSet, bot: Bot, o: NightOptions, on_prep: Callable = Callable()) -> NightState:
	var ns := NightState.new(cs, o)
	play(ns, bot, on_prep)
	return ns


## Plays a NightState to its end. on_prep(ns) is called after each prep, before Ready (for checks).
static func play(ns: NightState, bot: Bot, on_prep: Callable = Callable(), on_fight: Callable = Callable()) -> void:
	var guard: int = 0
	while not ns.is_over() and guard < 40:
		guard += 1
		bot.prep(ns)
		if ns.board.is_empty():
			bot.arrange(ns)
		if on_prep.is_valid():
			on_prep.call(ns)
		var s: FightSetup = ns.ready_up()
		if s == null:
			s = ns.ready_up()   # the 10th-slot warning: Ready again
		if s == null:
			push_error("RunSim: the bot could not start fight %d" % ns.fight)
			return
		ns.finish_fight(CombatSim.new(s).run())
		if on_fight.is_valid():
			on_fight.call(ns)


## A random romance option for a run (the partner).
static func random_partner(cs: ContentSet, run_seed: int) -> StringName:
	var opts: Array[UnitData] = cs.romance_options()
	var rng := Pcg32.new(run_seed, SIM_STREAM)
	return opts[rng.bounded(opts.size())].id


## One full run. Returns a summary Dictionary; with keep_saves, also "saves" (one save per night).
static func play_run(cs: ContentSet, kind: Bot.Kind, run_seed: int, run_number: int = 3, keep_saves: bool = false, partner: StringName = &"", forced_trait: StringName = &"", difficulty_pm: int = 1000) -> Dictionary:
	var cfg: EconomyConfig = cs.config
	var bot: Bot = Bot.make(kind, run_seed)
	if forced_trait != &"":
		bot.force_trait(forced_trait)
	var p: StringName = partner if partner != &"" else random_partner(cs, run_seed)
	var castle: int = cfg.castle_health
	var gold: int = cfg.start_gold
	var used_mid: Array[StringName] = []
	var used_ne: Array[StringName] = []
	var fight_wins: Array = []      # per night: PackedByteArray of 1/0 per fight
	var saves: Array = []
	var nights_done: int = 0
	var gold_spent_rerolls: int = 0
	var level_ups: int = 0
	var trait_end: Array = []
	for night: int in range(1, 5):
		var o := NightOptions.new()
		o.run_seed = run_seed
		o.night = night
		o.run_number = run_number
		o.start_level = cfg.base_start_level[night - 1]
		o.start_gold = gold
		o.castle_health = castle
		o.partner = p
		o.night_effect = NightOptions.ROLL
		o.enemy_type = NightOptions.ROLL
		o.difficulty_pm = difficulty_pm
		o.used_midnight.assign(used_mid)
		o.used_night_effects.assign(used_ne)
		if run_number >= 2:
			for u: UnitData in cs.recruits:
				o.unlocked_units.append(String(u.id))
		var ns: NightState = play_night(cs, bot, o)
		var w := PackedByteArray()
		for r: FightResult in ns.results:
			w.append(1 if r.won() else 0)
		fight_wins.append(w)
		gold_spent_rerolls += ns.rerolls * cfg.reroll_price
		level_ups += ns.level_ups
		trait_end.append(String(bot.focus_trait))
		if keep_saves:
			saves.append(SaveSystem.make_save(cs, ns))
		castle = ns.castle.castle_health
		used_mid.assign(ns.opts.used_midnight)
		used_ne.assign(ns.opts.used_night_effects)
		gold = ns.gold + cfg.night_pay
		nights_done = night
		if ns.castle.is_fallen():
			break
		bot.new_night()   # the army resets each night, so B2 picks its trait again
	var won: int = 0
	var lost: int = 0
	for w: PackedByteArray in fight_wins:
		for x: int in w:
			if x == 1:
				won += 1
			else:
				lost += 1
	var out: Dictionary = {
		"seed": run_seed, "bot": Bot.kind_name(kind), "partner": String(p), "won_run": castle > 0,
		"castle": castle, "nights": nights_done, "fights_won": won, "fights_lost": lost,
		"fight_wins": fight_wins, "reroll_gold": gold_spent_rerolls, "level_ups": level_ups, "traits": trait_end,
	}
	if keep_saves:
		out["saves"] = saves
	return out


## A target for D10 / D13: a random unit of this cost from tonight's units (never the partner).
static func pick_target(ns: NightState, cost: int, run_seed: int) -> StringName:
	var pool: Array[StringName] = []
	for u: UnitData in ns.tonight:
		if u.cost == cost:
			pool.append(u.id)
	if pool.is_empty():
		return &""
	var rng := Pcg32.new(run_seed, SIM_STREAM + 1)
	return pool[rng.bounded(pool.size())]


## Gold spent so far on buys and rerolls, minus sells.
static func gold_spent(ns: NightState) -> int:
	var t: int = 0
	for e: Array in ns.gold_log:
		if e[0] == "buy" or e[0] == "reroll" or e[0] == "sell":
			t -= int(e[1])
	return t


## D10 / D13: one night where a bot chases one unit. FOCUS (D10) = B2 that wants the unit;
## ALL_IN (D13) = buys every copy and rerolls while gold lasts.
## Returns {target, first2, first3 (the fight whose Ready first had a 2★ / 3★, 0 = never), spent3, spent}.
static func chase_night(cs: ContentSet, kind: Bot.Kind, run_seed: int, night: int, start_level: int, start_gold: int, cost: int, partner: StringName = &"") -> Dictionary:
	var o := NightOptions.new()
	o.run_seed = run_seed
	o.night = night
	o.run_number = 3
	o.start_level = start_level
	o.start_gold = start_gold
	o.partner = partner if partner != &"" else random_partner(cs, run_seed)
	o.night_effect = NightOptions.ROLL
	o.enemy_type = NightOptions.ROLL
	var ns := NightState.new(cs, o)
	var bot: Bot = Bot.make(kind, run_seed)
	bot.target = pick_target(ns, cost, run_seed)
	var out: Dictionary = {"target": String(bot.target), "partner": String(o.partner), "first2": 0, "first3": 0, "spent3": -1}
	if bot.target == &"":
		out["spent"] = 0
		return out
	play(ns, bot, func(n: NightState) -> void:
		var star: int = Bot.best_star(n, bot.target)
		if star >= 2 and out["first2"] == 0:
			out["first2"] = n.fight
		if star >= 3 and out["first3"] == 0:
			out["first3"] = n.fight
			out["spent3"] = gold_spent(n))
	out["spent"] = gold_spent(ns)
	out["fights_won"] = ns.results.filter(func(r: FightResult) -> bool: return r.won()).size()
	return out


# ================================================================ full run (M4): days, relics, bosses

## B2's day plans (GDD §5 D3): NOTHING = spend nothing; SMART = the smart day (B2's normal plan);
## HIRE = Hire every day; ROMANCE = both Hang Outs every day, partner first. HEAL, TREASURY, BARRACKS and
## BUILDINGS are more fixed plans ("no fixed plan beats smart day").
enum DayPlan { NOTHING, HEAL, HIRE, TREASURY, BARRACKS, BUILDINGS, SMART, ROMANCE }

const PLAN_NAMES: PackedStringArray = ["nothing", "heal", "hire", "treasury", "barracks", "buildings", "smart", "romance"]
## B2's fixed relic list, best first (GDD §8c: picks relics from a fixed list).
const RELIC_ORDER: Array[StringName] = [&"battle_standard", &"crest", &"war_drums", &"iron_wall", &"rank_and_file", &"old_comrades", &"mana_crystals", &"field_medic", &"fletchers_guild", &"hiring_sergeant", &"old_bell"]


## One day with a plan. Returns tonight's options (the day's buys are made).
static func play_day(day: DayState, plan: DayPlan, bot: Bot) -> NightOptions:
	if day.event_pending():
		# Take the free answer unless the paid one is cheap next to our gold.
		var price: int = day.event.price
		if not day.choose_event(0 if price > 0 and day.gold_now() >= price + 20 else 1):
			day.choose_event(0)
	var hurt: bool = day.castle_now() * 10 < day.run.castle_max * 7
	match plan:
		DayPlan.SMART:
			_smart_day(day)
		DayPlan.ROMANCE:
			day.buy("hang:" + String(day.run.partner))
			var others: Array[Dictionary] = day.unit_rows(true)
			for r: Dictionary in others:
				if day.count("hang") >= 2:
					break
				if not bool(r["partner"]) and bool(r["hang_ok"]):
					day.buy(String(r["hang_row"]))
		DayPlan.HEAL:
			while day.castle_now() < day.run.castle_max and day.buy(DayState.ROW_HEAL):
				pass
		DayPlan.HIRE:
			var picks: Array[UnitData] = day.tonight_units().filter(func(u: UnitData) -> bool: return u.id != day.run.partner and u.cost <= day.hire_max_cost())
			picks.sort_custom(func(a: UnitData, b: UnitData) -> bool:
				var fa: int = 1 if bot.focus_trait != &"" and a.has_trait(bot.focus_trait) else 0
				var fb: int = 1 if bot.focus_trait != &"" and b.has_trait(bot.focus_trait) else 0
				return fa > fb if fa != fb else (a.cost > b.cost if a.cost != b.cost else String(a.id) < String(b.id)))
			for u: UnitData in picks:
				if day.count("hire") >= day.dcfg.hire_limit:
					break
				day.buy("hire:" + String(u.id))
		DayPlan.TREASURY:
			day.buy("b:treasury")
		DayPlan.BARRACKS:
			day.buy("b:barracks")
		DayPlan.BUILDINGS:
			if not day.buy("b:treasury"):
				if not day.buy("b:chapel"):
					day.buy("b:barracks")
	if hurt and plan != DayPlan.NOTHING and plan != DayPlan.SMART:
		day.buy(DayState.ROW_HEAL)
	return day.start_night()


## The smart day (GDD §5 D3): Treasury on its first day only, Chapel on days 1-2 only, Heal when Damaged or
## Breached, Barracks when gold >= price + 10, a partner Hang Out if gold is left. Never buys a greyed row.
static func _smart_day(day: DayState) -> void:
	var first_day: int = 1 if day.run.features().has_day_1(day.run.effective_run()) else 2
	if day.day == first_day:
		day.buy("b:treasury")
	if day.day <= 2:
		day.buy("b:chapel")
	if day.castle_now() * 100 < day.run.castle_max * 75:
		day.buy(DayState.ROW_HEAL)
	var b: Dictionary = day.row_info("b:barracks")
	if not b.is_empty() and bool(b["ok"]) and day.gold_now() >= int(b["price"]) + 10:
		day.buy("b:barracks")
	day.buy("hang:" + String(day.run.partner))


## B2 picks a relic from its fixed list (War Drums: the trait it played most last night).
static func pick_relics(run: RunState) -> void:
	var guard: int = 0
	while not run.relic_choices.is_empty() and guard < 6:
		guard += 1
		var choice: StringName = run.relic_choices[0]
		if RelicData.choice_trait(choice) != &"":
			for c: StringName in run.relic_choices:
				if RelicData.choice_trait(c) == run.comrade_trait:
					choice = c
		else:
			var best: int = 1 << 20
			for c: StringName in run.relic_choices:
				var k: int = RELIC_ORDER.find(c)
				if k >= 0 and k < best:
					best = k
					choice = c
		run.pick_relic(choice)


## A full run (GDD §3): days between nights, relics after nights 1-3, bosses on nights 2 and 4, the
## final-boss retry. plan = -1: a day plan from the seed. bounty: 0 never, 1 always, 2 at castle 25+. Returns a summary like play_run.
## Sim profiles (GDD §8c): works = false -> Castle Works off; true -> every rank ("full meta", with
## start_perk set to the best perk). unlocks = false keeps relics 5-8 and the bought perks closed (a new
## player); the balance grid uses true. plan = -1: the smart day.
static func play_full_run(cs: ContentSet, dc: DayContent, kind: Bot.Kind, run_seed: int, run_number: int = 3, plan: int = -1, partner: StringName = &"", bounty: int = 0, level: int = 0, easy: bool = false, unlocks: bool = true, force_perk: StringName = &"", works: bool = false, start_perk: StringName = &"", forced_trait: StringName = &"", work_ranks: Dictionary[StringName, int] = {}) -> Dictionary:
	var profile := Profile.new()
	profile.runs_started = run_number - 1
	var p: StringName = partner if partner != &"" else random_partner(cs, run_seed)
	var run: RunState = RunState.start(cs, dc, profile, p, run_seed)
	var meta: MetaContent = load("res://data/meta/meta_content.tres")
	if not unlocks:
		run.closed = MetaRules.closed_for(meta, profile)
	if works:
		run.set_castle_works(meta, MetaRules.all_works(meta))
	elif not work_ranks.is_empty():   # some ranks only (price-by-power test, GDD §8c step 4)
		run.set_castle_works(meta, work_ranks)
	if start_perk != &"":
		run.set_starting_perk(meta.starting_perk(start_perk))
	if level > 0 or easy:
		MetaRules.set_difficulty(meta, run, level, easy)   # D44
	var bot: Bot = Bot.make(kind, run_seed)
	if forced_trait != &"":
		bot.force_trait(forced_trait)
	var dp: DayPlan = (plan if plan >= 0 else DayPlan.SMART) as DayPlan
	var fight_wins: Array = []
	var bosses: Array[int] = [0, 0]   # beaten, fought
	var retries: int = 0
	var max_hit: Array[int] = [0]   # the most castle damage from one fight (D37)
	var level_ups: Array[int] = [0]
	var close: Array[int] = [0, 0, 0, 0]   # close wins, normal wins on nights 2-4, timeouts, wins with <= 2 alive
	var tick_list := PackedInt32Array()   # ticks of the normal wins on nights 2-4
	var coffers_max: Array[int] = [0]   # D33: the most gold left at home at a Start Night
	var coffers_list := PackedStringArray()   # D33: coffers at each Start Night
	var castle_after := PackedStringArray()   # D106: castle health after each night (permille of max)
	var last_prep_gold: Array[int] = [0]   # D33: gold left unspent when the run's last fight starts
	var guard: int = 0
	while not run.is_over() and guard < 20:
		guard += 1
		var o: NightOptions
		if run.phase == RunState.Phase.DAY:
			var perks: Array[PartnerPerkData] = run.perk_choices()
			if force_perk != &"" and run.night >= RunState.PERK_DAY and run.partner_perk == &"":
				run.partner_perk = force_perk   # D43: B2 forced into one perk, whatever her hearts
			elif not perks.is_empty():
				run.pick_perk(perks[perks.size() - 1].id)   # B2 takes the newest (strongest) perk open
			o = play_day(DayState.new(run), dp, bot)
			coffers_max[0] = maxi(coffers_max[0], run.coffers)
			coffers_list.append(str(run.coffers))
		else:
			o = NightOptions.from_dict(run.night_opts) if not run.night_opts.is_empty() else run.night_options()
			run.night_opts = o.to_dict()
		if run.assist_retry != RunState.Retry.OFF and not run.night_retried:
			run.keep_dawn_save()
		var ns := NightState.new(cs, o)
		play(ns, bot, func(n: NightState) -> void:
			last_prep_gold[0] = n.gold + run.coffers
			# bounty 1: always on; 2: only while the castle has 25+ health (D62).
			if bounty > 0 and n.can_toggle_bounty() and not n.bounty and (bounty == 1 or n.castle.castle_health >= 25):
				n.toggle_bounty(),
			func(n: NightState) -> void:
				max_hit[0] = maxi(max_hit[0], n.last_castle_damage))
		var w := PackedByteArray()
		for i: int in ns.results.size():
			var r: FightResult = ns.results[i]
			w.append(1 if r.won() else 0)
			if r.outcome == FightResult.Outcome.LOSS_TIME:
				close[2] += 1
			# Close-fight band (§8c step 2): normal fights of nights 2-4 won with <= 2 units alive or after tick 500 (Final rush).
			if ns.night >= 2 and i < ns.fights - 1 and r.won():
				close[1] += 1
				if r.units_alive <= 2 or r.ticks > 500:
					close[0] += 1
				if r.units_alive <= 2:
					close[3] += 1
				tick_list.append(r.ticks)
		fight_wins.append(w)
		if ns.boss != null:
			bosses[1] += ns.retry + 1 if ns.results.size() >= ns.fights else 0
			bosses[0] += 1 if ns.boss_beaten else 0
		retries += ns.retry
		level_ups[0] += ns.level_ups
		run.finish_night(ns)
		if run.is_over() and not run.won and ns.castle.is_fallen() and run.can_retry_night():
			run = run.retry_night()   # Assist: the night plays again from its start
			bot.new_night()
			continue
		run.night_retried = false
		castle_after.append(str(run.castle_health * 1000 / maxi(1, run.castle_max)))
		bot.new_night()
		if not run.is_over() and run.phase == RunState.Phase.DAY:
			pick_relics(run)
	var won: int = 0
	var lost: int = 0
	for w: PackedByteArray in fight_wins:
		for x: int in w:
			won += x
			lost += 1 - x
	return {
		"seed": run_seed, "bot": Bot.kind_name(kind), "partner": String(p), "won_run": run.won,
		"castle": run.castle_health, "nights": fight_wins.size(), "fights_won": won, "fights_lost": lost,
		"fight_wins": fight_wins, "plan": PLAN_NAMES[dp], "relics": run.relics.map(func(x: StringName) -> String: return String(x)),
		"bosses_beaten": bosses[0], "bosses_fought": bosses[1], "retries": retries, "gold_end": run.purse(),
		"max_hit_pm": max_hit[0] * 1000 / maxi(1, run.castle_max), "perk": String(run.partner_perk),
		"level_ups": level_ups[0], "coffers_max": coffers_max[0], "close_wins": close[0], "n24_wins": close[1],
		"timeouts": close[2], "few_alive": close[3], "win_ticks": tick_list, "castle_max": run.castle_max, "coffers": " ".join(coffers_list), "castle_after": " ".join(castle_after), "last_prep_gold": last_prep_gold[0],
	}
