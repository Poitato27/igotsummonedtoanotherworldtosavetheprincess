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
var run_number: int = 1
var veteran_start: bool = false
var partner: StringName = &"knight_commander"
## The night being played now, or the night the current day leads into.
var night: int = 1
var phase: Phase = Phase.NIGHT
var castle_health: int = 40
var castle_max: int = 40
var gold: int = 20
var buildings: Dictionary[StringName, int] = {}
var used_midnight: Array[StringName] = []
var used_night_effects: Array[StringName] = []
## Day events already seen this run (each event happens at most once a run).
var used_events: Array[StringName] = []
## Every gold change in the run: [source, amount, where] (where = "night 2" / "day 3"). GDD §3 gold log.
var gold_log: Array[Array] = []
## Bond points per unit when the run started (from the profile), and what this run added.
var bonds_start: Dictionary[StringName, int] = {}
var bond_run: Dictionary[StringName, int] = {}
## Steps and hearts filled this run, in order: {"unit": id, "stage": n, "where": "night 1"}.
var bond_steps: Array[Dictionary] = []
var fights_won: int = 0
var nights_survived: int = 0
var castle_lost_last_night: int = 0
var won: bool = false
## The options of the night being played (saved with the run; the night's own log replays it).
var night_opts: Dictionary = {}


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


func level_of(building: StringName) -> int:
	return buildings.get(building, 0)


## Night pay tonight: 8, or the Treasury's 13 / 18.
func night_pay(extra_levels: Dictionary = {}) -> int:
	var pay: int = cfg.night_pay
	for b: BuildingData in day_content.buildings:
		var lv: int = level_of(b.id) + int(extra_levels.get(b.id, 0))
		if b.effect == BuildingData.Effect.NIGHT_PAY and lv > 0:
			pay = b.value_at(lv)
	return pay


## Start level tonight: base by night + Barracks + extra (Travelling Merchant), max 7.
func start_level(extra_levels: Dictionary = {}, extra: int = 0) -> int:
	var lv: int = cfg.base_start_level[clampi(night, 1, 4) - 1] + extra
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
	o.run_seed = run_seed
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
	return o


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
	var before: int = BondRules.stage(dcfg, u, bond_total(u.id))
	bond_run[u.id] = bond_this_run(u.id) + add
	var after: int = BondRules.stage(dcfg, u, bond_total(u.id))
	for s: int in range(before + 1, after + 1):
		bond_steps.append({"unit": String(u.id), "stage": s, "where": where})
	return add


## Would `want` bond fill a step or heart? (A Hang Out that does can't be undone, GDD §5.)
func bond_fills_step(u: UnitData, want: int) -> bool:
	var add: int = mini(want, bond_room(u))
	return BondRules.stage(dcfg, u, bond_total(u.id) + add) > BondRules.stage(dcfg, u, bond_total(u.id))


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
	used_midnight = ns.opts.used_midnight.duplicate()
	used_night_effects = ns.opts.used_night_effects.duplicate()
	for i: int in ns.results.size():
		if not ns.results[i].won():
			continue
		fights_won += 1
		if i >= ns.fight_boards.size():
			continue
		var seen: Dictionary[String, bool] = {}
		for raw: String in ns.fight_boards[i]:
			if seen.has(raw):
				continue   # copies don't stack
			seen[raw] = true
			var is_p: bool = raw.begins_with("*")
			var u: UnitData = content.unit_by_id(StringName(raw.trim_prefix("*")))
			if u != null:
				add_bond(u, dcfg.partner_bond_per_win if is_p else dcfg.bond_per_win, where)
	night_opts = {}
	if ns.castle.is_fallen():
		phase = Phase.OVER
		return
	nights_survived += 1
	if night >= NIGHTS:
		won = true
		phase = Phase.OVER
		return
	night += 1
	phase = Phase.DAY


## The profile after this run so far: bond totals (a lost run keeps them too).
func write_bonds(profile: Profile) -> void:
	for id: StringName in bond_run:
		profile.bonds[id] = bond_total(id)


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
		"night": night, "phase": phase, "castle_health": castle_health, "castle_max": castle_max, "gold": gold,
		"buildings": _sd(buildings), "used_midnight": _sa(used_midnight), "used_night_effects": _sa(used_night_effects), "used_events": _sa(used_events),
		"gold_log": gold_log, "bonds_start": _sd(bonds_start), "bond_run": _sd(bond_run), "bond_steps": bond_steps,
		"fights_won": fights_won, "nights_survived": nights_survived, "castle_lost_last_night": castle_lost_last_night,
		"won": won, "night_opts": night_opts,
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
	r.buildings = _dd(d.get("buildings", {}))
	r.used_midnight = _aa(d.get("used_midnight", []))
	r.used_night_effects = _aa(d.get("used_night_effects", []))
	r.used_events = _aa(d.get("used_events", []))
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
	r.won = bool(d.get("won", false))
	r.night_opts = d.get("night_opts", {})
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
