## Unlock Points, Castle Works, relic and perk buys, difficulty (GDD §6). Pure: reads and changes a Profile
## or a new RunState, nothing else.
class_name MetaRules
extends RefCounted


## Points for a finished run:
## max(floor, (1/fight won + 3/night survived + 5/boss beaten + 15 for a win) x difficulty bonus), rounded down.
## floor = 15 in your first 3 runs, else 0; Give up run (quit) gets no floor.
static func points(meta: MetaContent, fights_won: int, nights_survived: int, bosses: int, won: bool,
		difficulty: int, easy: bool, run_number: int, quit: bool) -> int:
	var raw: int = fights_won * meta.per_fight_won + nights_survived * meta.per_night_survived \
		+ bosses * meta.per_boss_beaten + (meta.for_run_win if won else 0)
	var pm: int = meta.easy_pm if easy else 1000 + difficulty * meta.per_difficulty_pm
	var pts: int = FixedMath.floor_div(raw * pm, 1000)
	var floor_ok: bool = not quit and run_number <= meta.floor_runs
	return maxi(pts, meta.floor_points) if floor_ok else pts


static func has(profile: Profile, u: UnlockData) -> bool:
	return profile.unlocked.has(String(u.id))


static func can_buy(meta: MetaContent, profile: Profile, u: UnlockData) -> bool:
	return u != null and not has(profile, u) and profile.unlock_points >= meta.price(u)


static func buy(meta: MetaContent, profile: Profile, u: UnlockData) -> bool:
	if not can_buy(meta, profile, u):
		return false
	profile.unlock_points -= meta.price(u)
	profile.unlocked.append(String(u.id))
	return true


## Targets (relic and perk ids) this profile has bought.
static func open_targets(meta: MetaContent, profile: Profile) -> PackedStringArray:
	var out := PackedStringArray()
	for u: UnlockData in meta.unlocks:
		if has(profile, u):
			out.append(String(u.target))
	return out


## What a run started with this profile keeps closed: every relic and perk the profile hasn't bought.
static func closed_for(meta: MetaContent, profile: Profile) -> PackedStringArray:
	var open: PackedStringArray = open_targets(meta, profile)
	var out := PackedStringArray()
	for t: String in meta.locked_targets():
		if not open.has(t) and not out.has(t):
			out.append(t)
	return out


## Everything open (for test bots and the balance grid, which always use "all on").
static func everything(meta: MetaContent) -> PackedStringArray:
	return meta.locked_targets()


## Is this target free to use? Things that are not unlocks are always open.
static func is_open(meta: MetaContent, open: PackedStringArray, target: StringName) -> bool:
	return open.has(String(target)) or not meta.locked_targets().has(String(target))


# ================================================================ Castle Works

static func work_rank(profile: Profile, w: CastleWorkData) -> int:
	return int(profile.works.get(w.id, 0))


## Price of the next rank, or 0 when it is maxed.
static func work_next_price(profile: Profile, w: CastleWorkData) -> int:
	return w.price_for(work_rank(profile, w) + 1)


static func can_buy_work(profile: Profile, w: CastleWorkData) -> bool:
	return w != null and work_rank(profile, w) < w.max_rank() and profile.unlock_points >= work_next_price(profile, w)


static func buy_work(profile: Profile, w: CastleWorkData) -> bool:
	if not can_buy_work(profile, w):
		return false
	profile.unlock_points -= work_next_price(profile, w)
	profile.works[w.id] = work_rank(profile, w) + 1
	return true


## Every rank of every Castle Works (the "full meta" sim profile).
static func all_works(meta: MetaContent) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for w: CastleWorkData in meta.castle_works:
		out[w.id] = w.max_rank()
	return out


## The next thing to buy, cheapest first (run-end "Next: Walls 2, 80 points"). Empty when all is bought.
static func next_buy(meta: MetaContent, profile: Profile) -> Dictionary:
	var best: Dictionary = {}
	for w: CastleWorkData in meta.castle_works:
		var p: int = work_next_price(profile, w)
		if p > 0 and (best.is_empty() or p < int(best["price"])):
			best = {"name": "%s %d" % [w.display_name, work_rank(profile, w) + 1] if w.max_rank() > 1 else w.display_name, "price": p}
	for u: UnlockData in meta.unlocks:
		if not has(profile, u) and (best.is_empty() or meta.price(u) < int(best["price"])):
			best = {"name": u.display_name, "price": meta.price(u)}
	return best


## After a run ends: add its points. Returns the points added.
static func finish_run(meta: MetaContent, profile: Profile, run: RunState, quit: bool = false) -> int:
	var pts: int = points(meta, run.fights_won, run.nights_survived, bosses_of(run), run.won,
		run.difficulty, run.easy, run.run_number, quit)
	if everything_bought(meta, profile):
		profile.title_points += pts
	else:
		profile.unlock_points += pts
	profile.points_earned += pts
	return pts


## Bosses beaten this run (a saved int on RunState from M4's full run; 0 before that).
static func bosses_of(run: RunState) -> int:
	var v: Variant = run.get("bosses_beaten")
	return int(v) if v != null else 0


## Starting perks you can pick for a run with this partner: the free ones, bought ones, Tactician only
## once Level Up is on, and Sworn Shield only at the partner's Heart 5.
static func open_starting_perks(meta: MetaContent, profile: Profile, partner: UnitData, dcfg: DayConfig,
		level_up_on: bool) -> Array[StartingPerkData]:
	var out: Array[StartingPerkData] = []
	for p: StartingPerkData in meta.starting_perks:
		if p.needs_level_up and not level_up_on:
			continue
		if p.kind == StartingPerkData.Kind.SWORN_SHIELD:
			if partner == null or BondRules.open_stage(dcfg, partner, profile.bond(partner.id), profile.heart3_done.has(partner.id), profile.heart5_done.has(partner.id)) < 5:
				continue
		elif not p.free and not profile.unlocked.has(String(p.id)):
			continue
		out.append(p)
	return out


## Sets a new run's difficulty (GDD §6): Easy, or level 0-5 with every rule up to that level.
## Call it after the Castle Works and the starting perk, so Level 2's -5 comes off your real max.
static func set_difficulty(meta: MetaContent, run: RunState, level: int, easy: bool) -> void:
	run.difficulty = 0 if easy else clampi(level, 0, meta.max_difficulty)
	if easy:
		# "Easy" is the Story Assist preset now (GDD §6).
		run.set_assist(RunState.STORY[0], RunState.STORY[1], RunState.STORY[2])
		return
	run.easy = run.assisted()
	var add: int = 0
	if run.difficulty >= 2:
		add = -meta.l2_castle_less
	run.castle_max += add
	run.castle_health += add


## Fills tonight's difficulty rules into the night's options.
static func night_rules(meta: MetaContent, level: int, o: NightOptions) -> void:
	if level >= 1:
		var pm: int = meta.l1_budget_mid_pm if o.night == 2 or o.night == 3 else meta.l1_budget_pm
		if level >= 4:
			pm = FixedMath.apply_pm_round(pm, meta.l4_budget_pm)
			o.boss_double_rule = true
		o.difficulty_pm = FixedMath.apply_pm_round(o.difficulty_pm, pm)
	if level >= 3:
		o.reroll_price = meta.l3_reroll_price
	if level >= 5:
		o.enemy_health_pm = meta.l5_enemy_health_pm
		o.final_retry = false


## The highest level you may pick with a partner (GDD §6, per-partner climb): 1 above the highest level you
## beat with her (her first Normal win opens Level 1). With a partner you never climbed with, up to 2 below
## your best level with anyone. No partner given: the best over all partners (old callers, menus).
static func max_open_difficulty(meta: MetaContent, profile: Profile, partner: StringName = &"") -> int:
	var best_any: int = -1   # highest level beaten with anyone (-1 = no win yet)
	for id: StringName in profile.best_difficulty:
		best_any = maxi(best_any, profile.best_difficulty[id])
	if partner == &"":
		return mini(best_any + 1, meta.max_difficulty)
	var own: int = int(profile.best_difficulty.get(partner, -1))
	var open: int = maxi(own + 1, best_any - 2)
	return clampi(open, 0, meta.max_difficulty)


## A won run: remember the highest level beaten with this partner (Easy and Assist don't count).
## Castle Works off ("Bare"): also marks the level in profile.bare_wins.
static func record_win(profile: Profile, run: RunState) -> void:
	if not run.won or run.easy:
		return
	if run.difficulty > int(profile.best_difficulty.get(run.partner, -1)):
		profile.best_difficulty[run.partner] = run.difficulty
	if run.bare:
		var key: String = "%s:%d" % [run.partner, run.difficulty]
		if not profile.bare_wins.has(key):
			profile.bare_wins.append(key)


## One line for the partner pick: "Best: Level 2 · Next: Reroll ◉3" (GDD §6).
static func climb_line(meta: MetaContent, profile: Profile, partner: StringName) -> String:
	var own: int = int(profile.best_difficulty.get(partner, -1))
	var best: String = "Best: none yet" if own < 0 else ("Best: Normal" if own == 0 else "Best: Level %d" % own)
	var next: int = own + 1
	if next > meta.max_difficulty:
		return best + " · every level beaten"
	return "%s · Next: %s" % [best, level_rule(meta, next)]


## The new rule a level adds, in a few words.
static func level_rule(meta: MetaContent, level: int) -> String:
	match level:
		0:
			return "Normal"
		1:
			return "enemies +10%"
		2:
			return "castle −%d" % meta.l2_castle_less
		3:
			return "Reroll ◉%d" % meta.l3_reroll_price
		4:
			return "enemies +12%, Malgrave's 2nd rule"
		5:
			return "no final retry"
	return "Level %d" % level


static func everything_bought(meta: MetaContent, profile: Profile) -> bool:
	for w: CastleWorkData in meta.castle_works:
		if work_rank(profile, w) < w.max_rank():
			return false
	for u: UnlockData in meta.unlocks:
		if not has(profile, u):
			return false
	return true
