## One run (GDD §3): 4 nights with a day before each night (no day 1 on run 1). Pure logic, no Nodes.
## What carries over between nights lives here: castle health, gold, buildings, used Night Effects and
## Midnight Bonuses, your partner and bond points. The night itself is a NightState made from
## `night_options()`; the day is a DayState that changes this run only when you press Start Night.
class_name RunState
extends RefCounted

enum Phase { NIGHT, DAY, OVER }

const NIGHTS: int = 4

var content: ContentSet
var day_content: DayContent
var cfg: EconomyConfig
var dcfg: DayConfig

var run_seed: int = 1
## Night 1 of run 1 has a fixed seed, so every first-time player gets the same gentle first night
## (a locked replay test per romance option checks it).
const RUN1_NIGHT1_SEED: int = 20261216
var run_number: int = 1
var veteran_start: bool = false
var partner: StringName = &"knight_commander"
## The night being played now, or the night the current day leads into.
var night: int = 1
var phase: Phase = Phase.NIGHT
var castle_health: int = 40
var castle_max: int = 40
## Gold in your purse. At Start Night on days 1-3 you carry max ◉25 (War Chest, GDD §3); the rest waits in
## `coffers` and is back at the next dawn (DayState.gold_now counts it). It is one purse, not a 2nd currency.
var gold: int = 20
var coffers: int = 0
## Castle Works ranks this run (copied from the profile at run start; empty = Castle Works off).
var works: Dictionary[StringName, int] = {}
var buildings: Dictionary[StringName, int] = {}
var used_midnight: Array[StringName] = []
var used_night_effects: Array[StringName] = []
## Day events already seen this run (each event happens at most once a run).
var used_events: Array[StringName] = []
## Relics picked this run (GDD §4), and the choices waiting at the end of a night (empty = no pick waiting).
var relics: Array[StringName] = []
var relic_choices: Array[StringName] = []
## Extra relic picks waiting (a Bounty win: pick 1 of 2 after the normal pick).
var extra_relic_picks: int = 0
## Relics offered and not taken this run: they come back only to fill an offer (GDD §4).
var relics_passed: Array[StringName] = []
## The last pick had no relic to show and gave gold instead (card "No new relic tonight").
var relic_gold_note: bool = false
## Assist (GDD §6, instead of an easy mode): extra castle health, enemy strength (per mille, one more
## multiply after difficulty), retry a lost night (0 off, 1 once a run, 2 every night). Any of them on =
## an assisted run (points ×1.0, no Best win, no level). `easy` mirrors assisted() for old callers.
enum Retry { OFF, ONCE, EVERY_NIGHT }
var assist_castle: int = 0
var assist_enemy_pm: int = 1000
var assist_retry: int = Retry.OFF
var assist_retries_used: int = 0
## The run as it was at the last Start Night (for the Assist night retry). Not inside itself.
var dawn_save: Dictionary = {}
## The castle just fell and Assist put the run back to that night's start.
var night_retried: bool = false
## Last night's final field for formation memory ("hex:group:cost").
var formation: PackedStringArray = PackedStringArray()
## The castle was Strong at every dawn so far ("Held Strong" badge on a won run, GDD §6).
var always_strong: bool = true
## Her asks this run (AskRules.Ask, in order) and how many were done.
var asks_used: Array[int] = []
var asks_done: int = 0
## Ask templates done this run (with your partner) and the Night Effects of the worries she told you
## (A Quiet Word). Added to the profile's heart memory when the run ends (her Heart 4 lines and scene).
var ask_log: Array[int] = []
var worry_log: PackedStringArray = PackedStringArray()
## Castle Works turned off at run start ("Castle Works: Off"): a win gets the "Bare" mark.
var bare: bool = false
## Last night's final field (no partner): 2 come back in the next night's first shop.
var back_units: PackedStringArray = PackedStringArray()
## Crest's trait.
var crest_trait: StringName = &""
## Old Comrades: last night's top trait. War Drums: the picked trait.
var comrade_trait: StringName = &""
var war_drums_trait: StringName = &""
## The partner perk picked at dawn of day 3 (GDD §7), or &"" (none yet, or none open).
var partner_perk: StringName = &""
## Every gold change in the run: [source, amount, where] (where = "night 2" / "day 3"). GDD §3 gold log.
var gold_log: Array[Array] = []
## Bond points per unit when the run started (from the profile), and what this run added.
var bonds_start: Dictionary[StringName, int] = {}
var bond_run: Dictionary[StringName, int] = {}
## Steps and hearts filled this run, in order: {"unit": id, "stage": n, "where": "night 1"}.
var bond_steps: Array[Dictionary] = []
## Romance options whose Heart 3 challenge is done (from the profile + this run).
var heart3_done: Array[StringName] = []
## Heart 5 (GDD §7): done list and counters, copied from the profile and written back with the bonds.
var heart5_done: Array[StringName] = []
var heart5_boss_wins: Dictionary[StringName, int] = {}
var heart5_partner_runs: Dictionary[StringName, int] = {}
## Boss wins needed (path 2) and partner runs to night 4 needed (path 3).
const HEART5_BOSS_WINS: int = 3
const HEART5_PARTNER_RUNS: int = 2
## Romance options whose Heart 3 opened this run and that Lord Malgrave hasn't taunted yet (GDD §7).
var leader_taunts: Array[StringName] = []
## Heart 3 backup: the partner's backup is on this run (she reached 60 points in an earlier run), and the
## fights won this run with her on the board. 4 wins open her Heart 3 ("she tells you anyway").
var backup_on: bool = false
var backup_wins: int = 0
const BACKUP_WINS: int = 4
var fights_won: int = 0
var bosses_beaten: int = 0
var nights_survived: int = 0
var castle_lost_last_night: int = 0
## Last night: fights lost and whether her ask was done (her reacting dawn line, GDD §7).
var last_night_losses: int = 0
var last_night_ask_done: bool = false
var won: bool = false
## Unlock targets (units, relics, buildings, starting perks) NOT open this run (GDD §6). Set from the
## profile by RunFlow at the start; empty = everything open (tests and bots).
var closed: PackedStringArray = PackedStringArray()
## Difficulty level 0-5 picked at run start, and Easy (GDD §6). Used by Unlock Points and the night.
var difficulty: int = 0
var easy: bool = false
## The starting perk picked on the start menu (GDD §6), or null.
var starting_perk: StartingPerkData
## The options of the night being played (saved with the run; the night's own log replays it).
var night_opts: Dictionary = {}
## The castle state at the end of the last night (CastleState.State); Breach help keys off it all day.
var dawn_state: int = CastleState.State.STRONG


func _init(p_content: ContentSet, p_day: DayContent) -> void:
	content = p_content
	day_content = p_day
	cfg = content.config
	dcfg = day_content.config


## A new run. On run 1 there is no day 1: night 1 starts right after the partner pick.
static func start(p_content: ContentSet, p_day: DayContent, profile: Profile, p_partner: StringName, p_seed: int, veteran: bool = false) -> RunState:
	var r := RunState.new(p_content, p_day)
	r.run_seed = p_seed
	r.run_number = profile.runs_started + 1
	r.veteran_start = veteran
	r.partner = p_partner
	r.castle_max = r.cfg.castle_health
	r.castle_health = r.castle_max
	r.gold = 0
	r._gold("start gold", r.cfg.start_gold, "run start")
	for id: StringName in profile.bonds:
		r.bonds_start[id] = profile.bonds[id]
	r.heart3_done = profile.heart3_done.duplicate()
	r.heart5_done = profile.heart5_done.duplicate()
	r.heart5_boss_wins = profile.heart5_boss_wins.duplicate()
	r.heart5_partner_runs = profile.heart5_partner_runs.duplicate()
	r.backup_on = profile.heart3_armed.has(p_partner) and not profile.heart3_done.has(p_partner)
	r.night = 1
	r.phase = Phase.DAY if r.features().has_day_1(r.effective_run()) else Phase.NIGHT
	return r


func features() -> RunFeatures:
	return day_content.features


## The run number the night code sees (Veteran start turns everything on).
func effective_run() -> int:
	return features().effective_run(run_number, veteran_start)


func is_over() -> bool:
	return phase == Phase.OVER


## Picks the starting perk at run start and gives what it gives right away (gold, castle health).
func set_starting_perk(p: StartingPerkData) -> void:
	starting_perk = p
	if p == null:
		return
	match p.kind:
		StartingPerkData.Kind.START_GOLD, StartingPerkData.Kind.FREE_SCOUT_GOLD:
			_gold(p.display_name, p.value, "run start")
		StartingPerkData.Kind.CASTLE_HEALTH:
			castle_max += p.value
			castle_health += p.value


## Is the starting perk of this kind on?
func has_perk(kind: StartingPerkData.Kind) -> bool:
	return starting_perk != null and starting_perk.kind == kind


## Is this unit, relic, building or starting perk open this run (bought, or not an unlock)?
func is_open(target: StringName) -> bool:
	return not closed.has(String(target))


## The recruits in your company this run (GDD §4: Lirael and Thalia join from run 2).
func open_units() -> PackedStringArray:
	var out := PackedStringArray()
	if effective_run() < features().recruits_from:
		return out
	for u: UnitData in content.recruits:
		out.append(String(u.id))
	return out


## Your purse: gold plus the coffers (both are yours; the War Chest only limits what goes into a night).
func purse() -> int:
	return gold + coffers


## Castle Works for this run (GDD §6), from the profile's ranks (empty = "Castle Works: Off").
## Walls and Reserve act now; Tithe and Drill Yard act every night.
func set_castle_works(meta: MetaContent, ranks: Dictionary[StringName, int]) -> void:
	works = ranks.duplicate()
	var walls: int = work_total(meta, CastleWorkData.Effect.WALLS)
	castle_max += walls
	castle_health += walls
	var reserve: int = work_total(meta, CastleWorkData.Effect.RESERVE)
	if reserve > 0:
		_gold("Reserve", reserve, "run start")


## The summed effect of a kind of Castle Works this run (rank x value).
func work_total(meta: MetaContent, effect: CastleWorkData.Effect) -> int:
	var t: int = 0
	for w: CastleWorkData in meta.castle_works:
		if w.effect == effect:
			t += w.value * clampi(int(works.get(w.id, 0)), 0, w.max_rank())
	return t


static func meta_content() -> MetaContent:
	return load("res://data/meta/meta_content.tres")


## Heal Castle prices today (GDD §5): ◉5 / ◉8; Level 2+: ◉7 / ◉10.
func heal_prices() -> PackedInt32Array:
	return meta_content().l2_heal_prices if difficulty >= 2 else dcfg.heal_prices


func has_relic_kind(kind: RelicData.Kind) -> bool:
	for id: StringName in relics:
		var r: RelicData = day_content.relic(id)
		if r != null and r.kind == kind:
			return true
	return false


## Units in the shop pool this run: run 1's 18 plus the recruits from run 2.
func unit_pool() -> Array[UnitData]:
	return content.pool(open_units())


## Market bought (with today's levels): after Midnight the first reroll each fight is free.
func market_on(extra_levels: Dictionary = {}) -> bool:
	for b: BuildingData in day_content.buildings:
		if b.effect == BuildingData.Effect.FREE_FIRST_REROLL and level_of(b.id) + int(extra_levels.get(b.id, 0)) > 0:
			return true
	return false


func level_of(building: StringName) -> int:
	return buildings.get(building, 0)


## Night pay tonight: 8, or the Treasury's 11 / 14; +1 per Tithe rank (GDD §3).
func night_pay(extra_levels: Dictionary = {}) -> int:
	var pay: int = cfg.night_pay
	for b: BuildingData in day_content.buildings:
		var lv: int = level_of(b.id) + int(extra_levels.get(b.id, 0))
		if b.effect == BuildingData.Effect.NIGHT_PAY and lv > 0:
			pay = b.value_at(lv)
	return pay + (work_total(meta_content(), CastleWorkData.Effect.TITHE) if not works.is_empty() else 0)


## Start level tonight: base by night + Barracks + extra (Travelling Merchant), max 7.
func start_level(extra_levels: Dictionary = {}, extra: int = 0) -> int:
	var lv: int = cfg.base_start_level[clampi(night, 1, 4) - 1] + extra
	if has_perk(StartingPerkData.Kind.EARLY_LEVEL) and night <= starting_perk.value2:
		lv += starting_perk.value
	for b: BuildingData in day_content.buildings:
		var l: int = level_of(b.id) + int(extra_levels.get(b.id, 0))
		if b.effect == BuildingData.Effect.START_LEVEL and l > 0:
			lv += b.value_at(l)
	return mini(lv, dcfg.max_start_level)


## Castle health healed at dawn (Chapel).
func dawn_heal() -> int:
	var h: int = 0
	for b: BuildingData in day_content.buildings:
		if b.effect == BuildingData.Effect.DAWN_HEAL and level_of(b.id) > 0:
			h += b.value_at(level_of(b.id))
	return h


## The base options for tonight; the day adds its buys (DayState.night_options).
func night_options() -> NightOptions:
	var o := NightOptions.new()
	# Run 1, night 1 always plays the same (GDD §7 "First run"): fixed seed, Shieldwall enemies.
	o.run_seed = RUN1_NIGHT1_SEED if night == 1 and effective_run() == 1 else run_seed
	o.night = night
	o.run_number = effective_run()
	o.start_level = start_level()
	o.start_gold = gold
	o.night_pay = night_pay()
	o.castle_health = castle_health
	o.partner = partner
	o.night_effect = NightOptions.NONE if night <= 1 else NightOptions.ROLL
	o.enemy_type = NightOptions.ROLL
	o.used_midnight = used_midnight.duplicate()
	o.used_night_effects = used_night_effects.duplicate()
	o.unlocked_units = open_units()
	o.market_free_reroll = market_on()
	MetaRules.night_rules(meta_content(), difficulty, o)
	if assist_enemy_pm != 1000:
		o.difficulty_pm = FixedMath.apply_pm_round(o.difficulty_pm, assist_enemy_pm)
	if not works.is_empty():
		o.drill_yard_pm = work_total(meta_content(), CastleWorkData.Effect.DRILL_YARD)
	o.level_up_half = has_perk(StartingPerkData.Kind.CHEAP_LEVEL_UP)
	var pu: UnitData = content.unit_by_id(partner)
	if has_perk(StartingPerkData.Kind.SWORN_SHIELD) and pu != null:
		o.partner_2star_night = maxi(1, pu.partner_2star_night - starting_perk.value)
	if night >= 2:
		o.back_units = back_units.duplicate()
		o.formation = formation.duplicate()
	if effective_run() >= features().asks_from:
		o.ask = AskRules.roll(run_seed, night, asks_used, content.unit_by_id(partner), unit_pool())
	for id: StringName in relics:
		var r: RelicData = day_content.relic(id)
		if r == null:
			continue
		o.relic_names.append(r.display_name)
		match r.kind:
			RelicData.Kind.STAT_ALL:
				o.relic_stats[int(r.stat)] = int(o.relic_stats.get(int(r.stat), 0)) + r.value
				o.relic_top_pm += r.top_value
			RelicData.Kind.RANK_AND_FILE:
				o.relic_rank_pm = r.value
				o.relic_rank_max = r.max_value
			RelicData.Kind.CREST:
				o.relic_crest_trait = crest_trait
			RelicData.Kind.FIELD_MEDIC:
				o.relic_heal_x = maxi(1, r.value)
			RelicData.Kind.IRON_WALL:
				o.relic_front_cut_pm = r.value
			RelicData.Kind.START_MANA:
				o.relic_start_mana += r.value
			RelicData.Kind.LESS_CASTLE_DAMAGE:
				o.relic_less_castle_damage += r.value
			RelicData.Kind.OLD_COMRADES:
				o.relic_comrade_trait = comrade_trait if night >= 2 else &""
				o.relic_comrade_cost = r.value
			RelicData.Kind.WAR_DRUMS:
				o.relic_war_drums_trait = war_drums_trait
				o.relic_war_drums_pm = r.value
			RelicData.Kind.TRAIT_DISCOUNT:
				o.relic_discount_trait = r.trait_id
				o.relic_discount = r.value
	# Lord Malgrave taunts about the oldest new Heart 3 before the next boss (nights 2 and 4).
	if (night == 2 or night == 4) and not leader_taunts.is_empty():
		o.leader_taunt = leader_taunts[0]
	# Bounty (run 4+): only the big fights of nights 1-3.
	o.bounty_allowed = night <= 3 and effective_run() >= features().bounty_from
	var perk: PartnerPerkData = day_content.perk(partner_perk) if partner_perk != &"" else null
	if perk != null and perk.unit == partner:
		o.perk_name = perk.display_name
		match perk.kind:
			PartnerPerkData.Kind.FRONT_ROW_STAT:
				o.perk_front_stat = int(perk.stat)
				o.perk_front_pm = perk.value
			PartnerPerkData.Kind.LOW_HEALTH_GUARD:
				o.perk_guard_below_pm = perk.below_pm
				o.perk_guard_cut_pm = perk.value
				o.perk_guard_ticks = perk.ticks
			PartnerPerkData.Kind.BACK_ROW_STAT:
				o.perk_back_stat = int(perk.stat)
				o.perk_back_pm = perk.value
			PartnerPerkData.Kind.START_MANA:
				o.perk_start_mana = perk.value
			PartnerPerkData.Kind.GOLD_PER_WIN:
				o.perk_gold_per_win = perk.value
			PartnerPerkData.Kind.ALLY_TRAIT_STAT:
				o.perk_ally_trait = perk.trait_id
				o.perk_ally_stat = int(perk.stat)
				o.perk_ally_pm = perk.value
	return o


# ================================================================ partner perks

## The day the partner perk is picked (GDD §7: dawn of day 3).
const PERK_DAY: int = 3


## Perks of the partner open now (Heart 2 opens the first, Heart 4 the second).
func open_perks() -> Array[PartnerPerkData]:
	var out: Array[PartnerPerkData] = []
	var u: UnitData = content.unit_by_id(partner)
	if u == null:
		return out
	var hearts: int = open_stage(u)
	for p: PartnerPerkData in day_content.perks_of(partner):
		if hearts >= p.heart:
			out.append(p)
	return out


## The perks to pick from right now: at dawn of day 3, once a run. Empty = no pick.
func perk_choices() -> Array[PartnerPerkData]:
	if phase != Phase.DAY or night != PERK_DAY or partner_perk != &"":
		return [] as Array[PartnerPerkData]
	return open_perks()


func pick_perk(id: StringName) -> bool:
	for p: PartnerPerkData in perk_choices():
		if p.id == id:
			partner_perk = id
			return true
	return false


# ================================================================ relics

## At the end of nights 1-3: pick 1 of 3 (run 1: 1 of 2 from the 4 simplest). `extra` = the Bounty pick: 1 of 2.
## From run 2 the offer is built in order (GDD §4): (1) 1 *buy* relic; (2) the rest from relics you have not
## passed this run, at most 1 of relics 1-4 while 2+ unheld relics 5-11 are open; (3) fill from relics 1-4,
## then from passed relics. Held relics never show. None at all: the pick gives +5 gold instead.
func offer_relics(extra: bool = false) -> void:
	relic_choices.clear()
	relic_gold_note = false
	var pool: Array[RelicData] = []
	for r: RelicData in day_content.relics:
		if r.enabled and is_open(r.id) and not relics.has(r.id) and (r.run_1 or effective_run() >= 2):
			pool.append(r)
	var n: int = 2 if effective_run() <= 1 or extra else 3
	if not extra and has_perk(StartingPerkData.Kind.MORE_RELIC_CHOICES):
		n += starting_perk.value
	var rng: Pcg32 = RngStreams.make(run_seed, RngStreams.Stream.RELICS, night, 0, 1 if extra else 0)
	if pool.is_empty():
		relic_gold_note = true
		_gold("empty relic pick", dcfg.empty_relic_gold, "night end")
		_next_relic_pick()
		return
	if effective_run() <= 1:
		while relic_choices.size() < n and not pool.is_empty():
			var k: int = rng.bounded(pool.size())
			relic_choices.append(pool[k].id)
			pool.remove_at(k)
		return
	var fresh: Array[RelicData] = []
	var passed: Array[RelicData] = []
	var later_open: int = 0
	for r: RelicData in pool:
		(passed if relics_passed.has(r.id) else fresh).append(r)
		if not r.run_1:
			later_open += 1
	# (1) one *buy* relic.
	var buys: Array[RelicData] = fresh.filter(func(r: RelicData) -> bool: return r.buy)
	if not buys.is_empty():
		var b: RelicData = buys[rng.bounded(buys.size())]
		relic_choices.append(b.id)
		fresh.erase(b)
	# (2) the rest from fresh relics, max 1 of relics 1-4 while 2+ relics 5-11 can show.
	var cap_simple: int = 1 if later_open >= 2 else n
	var simple: int = 0
	var held_back: Array[RelicData] = []
	while relic_choices.size() < n and not fresh.is_empty():
		var k: int = rng.bounded(fresh.size())
		var r: RelicData = fresh[k]
		fresh.remove_at(k)
		if r.run_1 and simple >= cap_simple:
			held_back.append(r)
			continue
		if r.run_1:
			simple += 1
		relic_choices.append(r.id)
	# (3) fill from relics 1-4, then from passed relics.
	for src: Array[RelicData] in [held_back, passed]:
		while relic_choices.size() < n and not src.is_empty():
			var k: int = rng.bounded(src.size())
			relic_choices.append(src[k].id)
			src.remove_at(k)


func pick_relic(id: StringName) -> bool:
	if not relic_choices.has(id):
		return false
	var r: RelicData = day_content.relic(RelicData.base_id(id))
	# War Drums and Crest: first the relic, then a trait (the choices become "<relic>:<trait>").
	if r != null and r.picks_trait() and RelicData.choice_trait(id) == &"":
		for c: StringName in relic_choices:
			if c != id and not relics_passed.has(c):
				relics_passed.append(c)
		relic_choices.clear()
		for t: TraitData in crest_traits() if r.kind == RelicData.Kind.CREST else war_drums_traits():
			relic_choices.append(StringName("%s%s%s" % [r.id, RelicData.TRAIT_SEP, t.id]))
		return true
	if r != null and r.kind == RelicData.Kind.WAR_DRUMS:
		war_drums_trait = RelicData.choice_trait(id)
	if r != null and r.kind == RelicData.Kind.CREST:
		crest_trait = RelicData.choice_trait(id)
	for c: StringName in relic_choices:
		var b: StringName = RelicData.base_id(c)
		if b != RelicData.base_id(id) and not relics_passed.has(b):
			relics_passed.append(b)
	relics.append(RelicData.base_id(id))
	relic_choices.clear()
	_next_relic_pick()
	return true


## Take the +5 gold card of an empty pick ("No new relic tonight").
func take_relic_gold() -> void:
	relic_gold_note = false
	_next_relic_pick()


func _next_relic_pick() -> void:
	if extra_relic_picks > 0:
		extra_relic_picks -= 1
		offer_relics(true)


## War Drums: traits with a main stat in your company.
func war_drums_traits() -> Array[TraitData]:
	var out: Array[TraitData] = []
	for t: TraitData in content.traits:
		if t.main_stat != Stat.Kind.NONE and TonightsUnits.active_traits(content.units).has(t.id):
			out.append(t)
	return out


## Crest: traits with 4+ units in your company (GDD §4).
func crest_traits() -> Array[TraitData]:
	var out: Array[TraitData] = []
	var company: Array[UnitData] = unit_pool()
	for t: TraitData in content.traits:
		var c: int = 0
		for u: UnitData in company:
			if u.has_trait(t.id):
				c += 1
		if c >= 4:
			out.append(t)
	return out


# ================================================================ bonds

func bond_total(id: StringName) -> int:
	return bonds_start.get(id, 0) + bond_run.get(id, 0)


func bond_this_run(id: StringName) -> int:
	return bond_run.get(id, 0)


## How much bond `want` would really add now: max 40 a run, never past the bar.
func bond_room(u: UnitData) -> int:
	var run_left: int = dcfg.bond_cap_per_run - bond_this_run(u.id)
	var bar_left: int = BondRules.bar_size(dcfg, u) - bond_total(u.id)
	return maxi(0, mini(run_left, bar_left))


func full_for_run(u: UnitData) -> bool:
	return bond_this_run(u.id) >= dcfg.bond_cap_per_run


## Adds bond (capped). Returns what was added. Records any step or heart it fills.
func add_bond(u: UnitData, want: int, where: String) -> int:
	var add: int = mini(want, bond_room(u))
	if add <= 0:
		return 0
	var before: int = _stage(u, bond_total(u.id))
	bond_run[u.id] = bond_this_run(u.id) + add
	var after: int = _stage(u, bond_total(u.id))
	for s: int in range(before + 1, after + 1):
		bond_steps.append({"unit": String(u.id), "stage": s, "where": where})
	return add


## Steps or hearts open now: points, and Heart 3 also needs its challenge (GDD §7).
func _stage(u: UnitData, points: int) -> int:
	return BondRules.open_stage(dcfg, u, points, heart3_done.has(u.id), heart5_done.has(u.id))


func open_stage(u: UnitData) -> int:
	return _stage(u, bond_total(u.id))


## Would `want` bond fill a step or heart? (A Hang Out that does can't be undone, GDD §5.)
func bond_fills_step(u: UnitData, want: int) -> bool:
	var add: int = mini(want, bond_room(u))
	return _stage(u, bond_total(u.id) + add) > _stage(u, bond_total(u.id))


# ================================================================ Assist

## Story: castle +40, enemies 70%, retry once. Story+: castle +40, enemies 55%, retry every night.
const ASSIST_CASTLE: Array[int] = [0, 20, 40]
const ASSIST_ENEMY: Array[int] = [1000, 850, 700, 550]
const STORY: Array[int] = [40, 700, Retry.ONCE]
const STORY_PLUS: Array[int] = [40, 550, Retry.EVERY_NIGHT]


## One run badge for the run-end screen: Held Strong, Bare, Assisted, or "".
func run_badge() -> String:
	if won and always_strong:
		return "Held Strong"
	if won and bare:
		return "Bare"
	if assisted():
		return "Assisted"
	return ""


func assisted() -> bool:
	return assist_castle > 0 or assist_enemy_pm != 1000 or assist_retry != Retry.OFF


## Sets Assist (at run start or at a dawn). The castle part moves max and current health by the change.
## Assist can't mix with levels 1-5: any Assist puts the run on Normal.
func set_assist(castle: int, enemy_pm: int, retry: int) -> void:
	var add: int = castle - assist_castle
	castle_max += add
	castle_health = maxi(1, castle_health + add)
	assist_castle = castle
	assist_enemy_pm = enemy_pm
	assist_retry = retry
	easy = assisted()
	if easy:
		difficulty = 0


## The castle fell tonight and Assist can play the night again from its start.
func can_retry_night() -> bool:
	if dawn_save.is_empty():
		return false
	match assist_retry:
		Retry.ONCE:
			return assist_retries_used == 0
		Retry.EVERY_NIGHT:
			return true
	return false


## Keeps the run as it is at Start Night (call right after DayState.start_night).
func keep_dawn_save() -> void:
	night_retried = false
	var d: Dictionary = to_dict()
	d.erase("dawn_save")
	dawn_save = d


## Puts the run back to the night's start (same gold, coffers, castle, bonds, Night Effect and waves).
## Returns the restored run; the retry count carries on.
func retry_night() -> RunState:
	var used: int = assist_retries_used + 1
	var back: RunState = RunState.from_dict(content, day_content, dawn_save)
	back.assist_retries_used = used
	back.dawn_save = dawn_save
	back.night_retried = true
	return back


# ================================================================ night end

## After a night: take its gold, castle health, used lists and bond (+1 per win for units on the board at
## fight start, +2 for the partner). Then the run moves on to the next day, or ends.
func finish_night(ns: NightState) -> void:
	var where: String = "night %d" % night
	var before: int = castle_health
	for e: Array in ns.gold_log:
		if str(e[0]) != "start gold":
			gold_log.append([e[0], e[1], where])
	gold = ns.gold
	castle_health = ns.castle.castle_health
	castle_lost_last_night = maxi(0, before - castle_health)
	last_night_losses = 0
	for r: FightResult in ns.results:
		if not r.won():
			last_night_losses += 1
	last_night_ask_done = ns.opts.ask != 0 and ns.ask_done_fight >= 0
	# The castle state is set at night end, before Chapel healing (GDD §3 Breach).
	dawn_state = CastleState.state_of(castle_health, castle_max)
	if dawn_state != CastleState.State.STRONG:
		always_strong = false
	used_midnight = ns.opts.used_midnight.duplicate()
	used_night_effects = ns.opts.used_night_effects.duplicate()
	for i: int in ns.results.size():
		if ns.results[i].won():
			fights_won += 1
	comrade_trait = ns.last_fight_top_trait()
	back_units = ns.last_fight_units()
	formation = ns.last_formation.duplicate()
	if ns.boss_beaten:
		bosses_beaten += 1
	if ns.opts.leader_taunt != &"" and ns.boss != null and ns.results.size() >= ns.fights:
		leader_taunts.erase(ns.opts.leader_taunt)
	var h3_before: int = heart3_done.size()
	_check_heart3(ns)
	_check_backup(ns)
	for i: int in range(h3_before, heart3_done.size()):
		leader_taunts.append(heart3_done[i])
	_check_heart5_bosses(ns)
	var gains: Dictionary[StringName, int] = night_bond(ns, ns.results.size())
	for id: StringName in gains:
		add_bond(content.unit_by_id(id), gains[id], where)
	# Her ask (GDD §7): +5 bond inside the cap.
	if ns.opts.ask != 0:
		asks_used.append(ns.opts.ask)
		if ns.ask_done_fight >= 0:
			asks_done += 1
			ask_log.append(ns.opts.ask)
			add_bond(content.unit_by_id(partner), AskRules.BOND, where)
	night_opts = {}
	if ns.castle.is_fallen():
		phase = Phase.OVER
		return
	nights_survived += 1
	if night == 3:
		_check_heart5_partner_run()
	if night >= NIGHTS:
		# Beat the night 4 boss to win the run (with no boss tonight, surviving is enough).
		won = ns.boss_beaten or ns.boss == null
		phase = Phase.OVER
		return
	extra_relic_picks = 1 if ns.bounty_won else 0
	offer_relics()
	night += 1
	phase = Phase.DAY


## Bond each unit earns from a night's wins so far (first `fights` fights): +1 per win on the board at fight
## start (copies don't stack), +2 for the partner, inside the caps. Doesn't change anything.
func night_bond(ns: NightState, fights: int) -> Dictionary[StringName, int]:
	var want: Dictionary[StringName, int] = {}
	for i: int in mini(fights, ns.results.size()):
		if not ns.results[i].won() or i >= ns.fight_boards.size():
			continue
		var seen: Dictionary[String, bool] = {}
		for raw: String in ns.fight_boards[i]:
			if seen.has(raw):
				continue
			seen[raw] = true
			var id := StringName(raw.trim_prefix("*"))
			var pw: int = dcfg.partner_bond_per_win if effective_run() < features().asks_from else dcfg.partner_bond_per_win_late
			want[id] = want.get(id, 0) + (pw if raw.begins_with("*") else dcfg.bond_per_win)
	var out: Dictionary[StringName, int] = {}
	for id: StringName in want:
		var u: UnitData = content.unit_by_id(id)
		if u != null:
			var add: int = mini(want[id], bond_room(u))
			if add > 0:
				out[id] = add
	return out


## Heart 3 challenge (GDD §7): win a fight with her on the board and 3 other different units with her
## Heart 3 trait (at fight start). Counts any time after Heart 2.
func _check_heart3(ns: NightState) -> void:
	for i: int in ns.results.size():
		if not ns.results[i].won() or i >= ns.fight_boards.size():
			continue
		var ids: Dictionary[StringName, bool] = {}
		for raw: String in ns.fight_boards[i]:
			ids[StringName(raw.trim_prefix("*"))] = true
		for id: StringName in ids:
			var u: UnitData = content.unit_by_id(id)
			if u == null or not u.is_romance() or u.heart3_trait == null or heart3_done.has(id):
				continue
			if bond_total(id) < 2 * dcfg.romance_heart:
				continue
			var others: int = 0
			for o: StringName in ids:
				var ou: UnitData = content.unit_by_id(o)
				if o != id and ou != null and ou.has_trait(u.heart3_trait.id):
					others += 1
			if others >= 3:
				heart3_done.append(id)


## Heart 5 paths 1 and 2 (GDD §7): a won boss fight with her on the board. Night 4 boss = done; else it
## counts toward 3 boss wins. Counts only once she has Heart 4 points.
func _check_heart5_bosses(ns: NightState) -> void:
	if ns.boss == null:
		return
	for i: int in range(ns.fights - 1, ns.results.size()):
		if not ns.results[i].won() or i >= ns.fight_boards.size():
			continue
		for raw: String in ns.fight_boards[i]:
			var id := StringName(raw.trim_prefix("*"))
			if not _heart5_counts(id):
				continue
			heart5_boss_wins[id] = heart5_boss_wins.get(id, 0) + 1
			if ns.night == 4 or heart5_boss_wins[id] >= HEART5_BOSS_WINS:
				heart5_done.append(id)


## Heart 5 path 3: the partner reached night 4 (called once, when night 3 is survived).
func _check_heart5_partner_run() -> void:
	if not _heart5_counts(partner):
		return
	heart5_partner_runs[partner] = heart5_partner_runs.get(partner, 0) + 1
	if heart5_partner_runs[partner] >= HEART5_PARTNER_RUNS:
		heart5_done.append(partner)


func _heart5_counts(id: StringName) -> bool:
	var u: UnitData = content.unit_by_id(id)
	return u != null and BondRules.uses_hearts(dcfg, u) and not heart5_done.has(id) \
		and heart3_done.has(id) and bond_total(id) >= 4 * dcfg.romance_heart


## Heart 3 backup: count wins with the partner on the board; at 4 her Heart 3 opens.
func _check_backup(ns: NightState) -> void:
	if not backup_on or heart3_done.has(partner):
		return
	var mark: String = "*" + String(partner)
	for i: int in ns.results.size():
		if ns.results[i].won() and i < ns.fight_boards.size() and ns.fight_boards[i].has(mark):
			backup_wins += 1
	if backup_wins >= BACKUP_WINS:
		heart3_done.append(partner)


## At run end: romance options that reached Heart 3 points this run without the challenge get the backup.
func arm_backups(profile: Profile) -> void:
	for id: StringName in bond_run:
		var u: UnitData = content.unit_by_id(id)
		if u == null or not u.is_romance() or heart3_done.has(id) or profile.heart3_armed.has(id):
			continue
		if bond_total(id) >= 3 * dcfg.romance_heart and bonds_start.get(id, 0) < 3 * dcfg.romance_heart:
			profile.heart3_armed.append(id)


## The profile after this run so far: bond totals (a lost run keeps them too).
## The run is over: her asks done and the worries she told go to the profile's heart memory.
func fold_memory(profile: Profile) -> void:
	for a: int in ask_log:
		profile.remember(partner, "asks", str(a))
	for w: String in worry_log:
		profile.remember(partner, "worries", w)
	ask_log.clear()
	worry_log.clear()


func write_bonds(profile: Profile) -> void:
	for id: StringName in bond_run:
		profile.bonds[id] = bond_total(id)
	for id: StringName in heart3_done:
		if not profile.heart3_done.has(id):
			profile.heart3_done.append(id)
	for id: StringName in heart5_done:
		if not profile.heart5_done.has(id):
			profile.heart5_done.append(id)
	profile.heart5_boss_wins = heart5_boss_wins.duplicate()
	profile.heart5_partner_runs = heart5_partner_runs.duplicate()


## Gold check (GDD §3): start gold + gold in - gold spent = gold now.
func gold_log_total() -> int:
	var t: int = 0
	for e: Array in gold_log:
		t += int(e[1])
	return t


## Gold in and out for the run-end screen.
func gold_in_out() -> Vector2i:
	var gin: int = 0
	var gout: int = 0
	for e: Array in gold_log:
		if int(e[1]) >= 0:
			gin += int(e[1])
		else:
			gout -= int(e[1])
	return Vector2i(gin, gout)


func _gold(source: String, amount: int, where: String) -> void:
	gold += amount
	gold_log.append([source, amount, where])


# ================================================================ save

func to_dict() -> Dictionary:
	return {
		"run_seed": run_seed, "run_number": run_number, "veteran_start": veteran_start, "partner": String(partner),
		"night": night, "phase": phase, "castle_health": castle_health, "castle_max": castle_max, "gold": gold, "coffers": coffers, "works": _sd(works),
		"buildings": _sd(buildings), "used_midnight": _sa(used_midnight), "used_night_effects": _sa(used_night_effects), "used_events": _sa(used_events), "relics": _sa(relics), "relic_choices": _sa(relic_choices), "heart3_done": _sa(heart3_done), "heart5_done": _sa(heart5_done),
		"heart5_boss_wins": _sd(heart5_boss_wins), "leader_taunts": _sa(leader_taunts), "heart5_partner_runs": _sd(heart5_partner_runs), "partner_perk": String(partner_perk),
		"backup_on": backup_on, "backup_wins": backup_wins,
		"gold_log": gold_log, "bonds_start": _sd(bonds_start), "bond_run": _sd(bond_run), "bond_steps": bond_steps,
		"fights_won": fights_won, "nights_survived": nights_survived, "castle_lost_last_night": castle_lost_last_night, "last_night_losses": last_night_losses, "last_night_ask_done": last_night_ask_done,
		"bosses_beaten": bosses_beaten,
		"extra_relic_picks": extra_relic_picks, "comrade_trait": String(comrade_trait), "war_drums_trait": String(war_drums_trait),
		"relics_passed": _sa(relics_passed), "relic_gold_note": relic_gold_note, "crest_trait": String(crest_trait), "back_units": Array(back_units), "bare": bare, "asks_used": asks_used, "always_strong": always_strong, "formation": Array(formation), "asks_done": asks_done, "ask_log": ask_log, "worry_log": Array(worry_log),
		"assist_castle": assist_castle, "assist_enemy_pm": assist_enemy_pm, "assist_retry": assist_retry,
		"assist_retries_used": assist_retries_used, "dawn_save": dawn_save, "night_retried": night_retried,
		"won": won, "night_opts": night_opts, "dawn_state": dawn_state, "closed": Array(closed), "difficulty": difficulty, "easy": easy,
		"starting_perk": String(starting_perk.id) if starting_perk != null else "",
	}


static func from_dict(p_content: ContentSet, p_day: DayContent, d: Dictionary) -> RunState:
	var r := RunState.new(p_content, p_day)
	r.run_seed = int(d.get("run_seed", 1))
	r.run_number = int(d.get("run_number", 1))
	r.veteran_start = bool(d.get("veteran_start", false))
	r.partner = StringName(str(d.get("partner", "knight_commander")))
	r.night = int(d.get("night", 1))
	r.phase = int(d.get("phase", 0)) as Phase
	r.castle_health = int(d.get("castle_health", 40))
	r.castle_max = int(d.get("castle_max", 40))
	r.gold = int(d.get("gold", 0))
	r.coffers = int(d.get("coffers", 0))
	r.works = _dd(d.get("works", {}))
	r.buildings = _dd(d.get("buildings", {}))
	r.used_midnight = _aa(d.get("used_midnight", []))
	r.used_night_effects = _aa(d.get("used_night_effects", []))
	r.used_events = _aa(d.get("used_events", []))
	r.relics = _aa(d.get("relics", []))
	r.relic_choices = _aa(d.get("relic_choices", []))
	r.partner_perk = StringName(str(d.get("partner_perk", "")))
	r.heart3_done = _aa(d.get("heart3_done", []))
	r.heart5_done = _aa(d.get("heart5_done", []))
	r.leader_taunts = _aa(d.get("leader_taunts", []))
	var hb: Dictionary = d.get("heart5_boss_wins", {})
	for k: Variant in hb:
		r.heart5_boss_wins[StringName(str(k))] = int(hb[k])
	var hp: Dictionary = d.get("heart5_partner_runs", {})
	for k: Variant in hp:
		r.heart5_partner_runs[StringName(str(k))] = int(hp[k])
	r.backup_on = bool(d.get("backup_on", false))
	r.backup_wins = int(d.get("backup_wins", 0))
	for e: Variant in d.get("gold_log", []):
		var a: Array = e
		r.gold_log.append([str(a[0]), int(a[1]), str(a[2]) if a.size() > 2 else ""])
	r.bonds_start = _dd(d.get("bonds_start", {}))
	r.bond_run = _dd(d.get("bond_run", {}))
	for e: Variant in d.get("bond_steps", []):
		var s: Dictionary = e
		r.bond_steps.append({"unit": str(s.get("unit", "")), "stage": int(s.get("stage", 0)), "where": str(s.get("where", ""))})
	r.fights_won = int(d.get("fights_won", 0))
	r.nights_survived = int(d.get("nights_survived", 0))
	r.castle_lost_last_night = int(d.get("castle_lost_last_night", 0))
	r.last_night_losses = int(d.get("last_night_losses", 0))
	r.last_night_ask_done = bool(d.get("last_night_ask_done", false))
	r.won = bool(d.get("won", false))
	r.bosses_beaten = int(d.get("bosses_beaten", 0))
	r.extra_relic_picks = int(d.get("extra_relic_picks", 0))
	r.relics_passed = _aa(d.get("relics_passed", []))
	r.relic_gold_note = bool(d.get("relic_gold_note", false))
	r.crest_trait = StringName(str(d.get("crest_trait", "")))
	r.back_units = PackedStringArray(d.get("back_units", []))
	r.bare = bool(d.get("bare", false))
	r.asks_used.clear()
	for a: Variant in d.get("asks_used", []):
		r.asks_used.append(int(a))
	r.asks_done = int(d.get("asks_done", 0))
	r.ask_log.clear()
	for a: Variant in d.get("ask_log", []):
		r.ask_log.append(int(a))
	r.worry_log = PackedStringArray(d.get("worry_log", []))
	r.always_strong = bool(d.get("always_strong", true))
	r.formation = PackedStringArray(d.get("formation", []))
	r.assist_castle = int(d.get("assist_castle", 0))
	r.assist_enemy_pm = int(d.get("assist_enemy_pm", 1000))
	r.assist_retry = int(d.get("assist_retry", 0))
	r.assist_retries_used = int(d.get("assist_retries_used", 0))
	r.dawn_save = d.get("dawn_save", {})
	r.night_retried = bool(d.get("night_retried", false))
	r.comrade_trait = StringName(str(d.get("comrade_trait", "")))
	r.war_drums_trait = StringName(str(d.get("war_drums_trait", "")))
	r.night_opts = d.get("night_opts", {})
	r.dawn_state = int(d.get("dawn_state", CastleState.State.STRONG))
	r.closed = PackedStringArray(d.get("closed", []))
	r.difficulty = int(d.get("difficulty", 0))
	r.easy = bool(d.get("easy", false))
	var sp: String = str(d.get("starting_perk", ""))
	if sp != "":
		r.starting_perk = (load("res://data/meta/meta_content.tres") as MetaContent).starting_perk(StringName(sp))
	return r


static func _sd(x: Dictionary) -> Dictionary:
	var o: Dictionary = {}
	for k: Variant in x:
		o[str(k)] = x[k]
	return o


static func _dd(x: Dictionary) -> Dictionary[StringName, int]:
	var o: Dictionary[StringName, int] = {}
	for k: Variant in x:
		o[StringName(str(k))] = int(x[k])
	return o


static func _sa(x: Array[StringName]) -> Array:
	return x.map(func(s: StringName) -> String: return String(s))


static func _aa(x: Array) -> Array[StringName]:
	var o: Array[StringName] = []
	for s: Variant in x:
		o.append(StringName(str(s)))
	return o
