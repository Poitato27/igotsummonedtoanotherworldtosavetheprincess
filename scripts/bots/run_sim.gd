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
static func play(ns: NightState, bot: Bot, on_prep: Callable = Callable()) -> void:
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
		var ns: NightState = play_night(cs, bot, o)
		var w := PackedByteArray()
		for r: FightResult in ns.results:
			w.append(1 if r.won() else 0)
		fight_wins.append(w)
		gold_spent_rerolls += ns.rerolls * cfg.reroll_price
		level_ups += 1 if ns.level_up_used else 0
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
