## Unlock Points and buying unlocks (GDD §6). Pure: reads and changes a Profile, nothing else.
class_name MetaRules
extends RefCounted


## Points for a finished run:
## max(floor, (1/fight won + 3/night survived + 5/boss beaten + 15 for a win) x difficulty bonus), rounded down.
## floor = 8 if you won 4+ fights or this was one of your first 3 runs; a quit run gets no floor.
static func points(meta: MetaContent, fights_won: int, nights_survived: int, bosses: int, won: bool,
		difficulty: int, easy: bool, run_number: int, quit: bool) -> int:
	var raw: int = fights_won * meta.per_fight_won + nights_survived * meta.per_night_survived \
		+ bosses * meta.per_boss_beaten + (meta.for_run_win if won else 0)
	var pm: int = meta.easy_pm if easy else 1000 + difficulty * meta.per_difficulty_pm
	var pts: int = FixedMath.floor_div(raw * pm, 1000)
	var floor_ok: bool = not quit and (fights_won >= meta.floor_fights or run_number <= meta.floor_runs)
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


## Targets (unit, relic, building, perk ids) this profile has: bought ones plus the free units.
static func open_targets(meta: MetaContent, profile: Profile) -> PackedStringArray:
	var out := PackedStringArray()
	for u: UnlockData in meta.unlocks:
		if has(profile, u):
			out.append(String(u.target))
	for id: StringName in profile.free_units:
		out.append(String(id))
	return out


## What a run started with this profile keeps closed: every unlock target the profile doesn't have.
static func closed_for(meta: MetaContent, profile: Profile) -> PackedStringArray:
	var open: PackedStringArray = open_targets(meta, profile)
	var out := PackedStringArray()
	for t: String in meta.locked_targets():
		if not open.has(t) and not out.has(t):
			out.append(t)
	for id: StringName in meta.free_after_run_1:
		if not open.has(String(id)) and not out.has(String(id)):
			out.append(String(id))
	return out


## Everything open (for test bots and the balance grid, which always use "all on").
static func everything(meta: MetaContent) -> PackedStringArray:
	var out := meta.locked_targets()
	for id: StringName in meta.free_after_run_1:
		out.append(String(id))
	return out


## Is this target free to use? Things that are not unlocks are always open.
static func is_open(meta: MetaContent, open: PackedStringArray, target: StringName) -> bool:
	return open.has(String(target)) or not (meta.locked_targets().has(String(target)) or meta.free_after_run_1.has(target))


## After a run ends: add its points (and on run 1 the 2 free units). Returns the points added.
static func finish_run(meta: MetaContent, profile: Profile, run: RunState, quit: bool = false) -> int:
	var pts: int = points(meta, run.fights_won, run.nights_survived, bosses_of(run), run.won,
		run.difficulty, run.easy, run.run_number, quit)
	if everything_bought(meta, profile):
		profile.title_points += pts
	else:
		profile.unlock_points += pts
	profile.points_earned += pts
	if run.run_number == 1:
		for id: StringName in meta.free_after_run_1:
			if not profile.free_units.has(id):
				profile.free_units.append(id)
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
static func set_difficulty(meta: MetaContent, run: RunState, level: int, easy: bool) -> void:
	run.easy = easy
	run.difficulty = 0 if easy else clampi(level, 0, meta.max_difficulty)
	var health: int = run.castle_max
	if easy:
		health = meta.easy_castle_health
	elif run.difficulty >= 2:
		health = meta.l2_castle_health
	var add: int = health - run.cfg.castle_health
	run.castle_max += add
	run.castle_health += add


## Fills tonight's difficulty rules into the night's options.
static func night_rules(meta: MetaContent, level: int, o: NightOptions) -> void:
	if level >= 1:
		o.difficulty_pm = FixedMath.apply_pm_round(o.difficulty_pm, meta.l1_budget_pm)
	if level >= 3:
		o.enemy_health_pm = meta.l3_enemy_health_pm
	if level >= 4:
		o.nerf_pm = meta.l4_nerf_pm
	if level >= 5:
		o.set("final_retry", false)   # M4's final boss retry; does nothing before M4


## The highest level you may pick: 1 above the highest level you beat with any partner (a Normal win = 0).
static func max_open_difficulty(meta: MetaContent, profile: Profile) -> int:
	var best: int = 0   # no win yet (Easy wins don't count)
	for id: StringName in profile.best_difficulty:
		best = maxi(best, profile.best_difficulty[id] + 1)
	return mini(best, meta.max_difficulty)


## A won run: remember the highest level beaten with this partner (Easy doesn't count).
static func record_win(profile: Profile, run: RunState) -> void:
	if not run.won or run.easy:
		return
	if run.difficulty > int(profile.best_difficulty.get(run.partner, -1)):
		profile.best_difficulty[run.partner] = run.difficulty


static func everything_bought(meta: MetaContent, profile: Profile) -> bool:
	for u: UnlockData in meta.unlocks:
		if not has(profile, u):
			return false
	return true
