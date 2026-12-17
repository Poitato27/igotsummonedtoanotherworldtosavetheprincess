## How a night starts. Saved at the top of every run log, so a replay builds the exact same night.
## M2a test setups (GDD §11): level 3 + 20 gold, level 4 + 30 gold, level 5 + 40 gold.
class_name NightOptions
extends RefCounted

const ROLL: StringName = &"roll"
const NONE: StringName = &"none"

var run_seed: int = 1
var night: int = 1
## Run number: Level Up is off on run 1, max 1 a prep on runs 2-3, max 2 from run 4 (GDD §3, §4).
var run_number: int = 2
var start_level: int = 3
var start_gold: int = 20
var castle_health: int = 40
var partner: StringName = &"knight_commander"
## A Night Effect id, ROLL (random, the normal game) or NONE.
var night_effect: StringName = NONE
## An enemy type id or ROLL.
var enemy_type: StringName = ROLL
## A setting, but it changes what happens, so it is part of the run (and the replay).
var auto_place: bool = true
## Midnight Bonus ids already used this run (they never repeat in a run).
var used_midnight: Array[StringName] = []
## Night Effect ids already used this run.
var used_night_effects: Array[StringName] = []
## Tutorial night: the guide runs (scenes/night/tutorial.gd).
var tutorial: bool = false
## Enemy budget per mille (1000 = normal). The sim uses it to find the right difficulty (GDD D9, D44).
var difficulty_pm: int = 1000
## Recruits (ids) in the company this run (GDD §4: Lirael and Thalia from run 2). Empty = run 1's 18.
var unlocked_units: PackedStringArray = PackedStringArray()
## Fixed tonight's units (tutorial); empty = picked as normal.
var forced_tonight: PackedStringArray = PackedStringArray()
## Fixed shops used in order before random shops (tutorial).
var forced_shops: Array[PackedStringArray] = []

# ---- From the day (M3)
## Night pay added at the start of the night (GDD §3: 8, 13 or 18 with the Treasury). 0 in free nights.
var night_pay: int = 0
## Units Hired in the day (GDD §5): each starts tonight on the bench at 2★, uses 3 shop copies and sells
## for 3 x its cost.
var hired: PackedStringArray = PackedStringArray()
## Refugees (event): a 1★ unit on the bench that uses 1 shop copy and sells for 0.
var refugees: PackedStringArray = PackedStringArray()
## Hang Out with a non-partner unit (GDD §5): +hang_out_copies copies of each in the shop tonight.
var hang_out_units: PackedStringArray = PackedStringArray()
var hang_out_copies: int = 2
## Extra start mana for the partner in every fight (Rested, GDD §5). 0 = not Rested.
var partner_start_mana: int = 0
## Free rerolls at the start of the night (A Quiet Word).
var free_rerolls: int = 0
## Extra gold after fight 1 (A Quiet Word).
var gold_after_fight_1: int = 0
## Tactician (GDD §6): Level Up costs half, rounded down. Sworn Shield: the night the partner turns 2★
## (0 = her own partner_2star_night).
var level_up_half: bool = false
var partner_2star_night: int = 0
## Difficulty (GDD §6): extra enemy health per mille (level 5) and the reroll price (level 3; 0 = normal).
var enemy_health_pm: int = 0
var reroll_price: int = 0
## Drill Yard (Castle Works, GDD §6): +per mille on the base health and attack of your units.
var drill_yard_pm: int = 0
## Market (cut for 1.0, GDD §11; code kept): after Midnight, the first reroll before each fight is free.
var market_free_reroll: bool = false
## Traitor in the Walls ignored and the coin came up bad: no free shop before the big fight.
var no_shop_before_big_fight: bool = false
## Bounty can be turned on for this night's big fight (run 4+, nights 1-3; GDD §3, D62).
var bounty_allowed: bool = false
## The final boss can be retried (off on difficulty level 5, M5).
var final_retry: bool = true
## Level 4 (GDD §6): Lord Malgrave also uses the rule of the night-2 boss you did not meet.
var boss_double_rule: bool = false
## Relics you own (GDD §4): +% stats for all your units, start mana, and castle damage taken.
var relic_stats: Dictionary = {}          # Stat.Kind (int) -> per mille
var relic_start_mana: int = 0
var relic_less_castle_damage: int = 0
## Old Comrades: tonight starts with a free 1★ unit of this trait (cost relic_comrade_cost, else 1).
var relic_comrade_trait: StringName = &""
var relic_comrade_cost: int = 2
## War Drums: this trait gets relic_war_drums_pm of its main stat.
var relic_war_drums_trait: StringName = &""
var relic_war_drums_pm: int = 0
## Fletchers' Guild: units with this trait cost relic_discount less (min 1).
var relic_discount_trait: StringName = &""
var relic_discount: int = 0
## Battle Standard: the highest-cost unit gets this much more health (per mille, inside the limit).
var relic_top_pm: int = 0
## Rank and File: +relic_rank_pm health per different 1-cost unit on your field, max relic_rank_max.
var relic_rank_pm: int = 0
var relic_rank_max: int = 0
## Crest: this trait gets +1 every night and never rolls as a Night Effect.
var relic_crest_trait: StringName = &""
## Field Medic: a Cleric's first heal of a fight × this (1 = off).
var relic_heal_x: int = 1
## Last night's final field ("hex:group:cost"): formation memory for the first prep (GDD §4).
var formation: PackedStringArray = PackedStringArray()
## Her ask tonight (AskRules.Ask; 0 = none).
var ask: int = 0
## Last night's final field (unit ids, no partner): 2 of them come back in the first shop (GDD §4).
var back_units: PackedStringArray = PackedStringArray()
## Iron Wall: your front row takes this much less damage (per mille).
var relic_front_cut_pm: int = 0
## Relic names, for the buff list.
var relic_names: PackedStringArray = PackedStringArray()
## The partner perk (GDD §7), from night 3. Front row: +% on one stat while she stands in the front
## row. Guard: once a fight, under `perk_guard_below_pm` health she takes less damage for a while.
var perk_name: String = ""
var perk_front_stat: int = 0             # Stat.Kind, 0 = none
var perk_front_pm: int = 0
var perk_guard_below_pm: int = 0
var perk_guard_cut_pm: int = 0
var perk_guard_ticks: int = 0
## Back row: like front row, but while she stands in the back row (M6 perks).
var perk_back_stat: int = 0
var perk_back_pm: int = 0
var perk_start_mana: int = 0
var perk_gold_per_win: int = 0
## Her other units of this trait get +perk_ally_pm on perk_ally_stat.
var perk_ally_trait: StringName = &""
var perk_ally_stat: int = 0
var perk_ally_pm: int = 0
## Lord Malgrave's taunt before tonight's boss: a romance option whose Heart 3 opened this run (or &"").
var leader_taunt: StringName = &""


static func setup(index: int) -> NightOptions:
	var o := NightOptions.new()
	match index:
		0:
			o.night = 1
			o.start_level = 3
			o.start_gold = 20
			o.night_effect = NONE
		1:
			o.night = 2
			o.start_level = 4
			o.start_gold = 30
			o.night_effect = &"iron_rain"
		_:
			o.night = 3
			o.start_level = 5
			o.start_gold = 40
			o.night_effect = &"holy_night"
	return o


static func setup_name(index: int) -> String:
	return ["Night 1 · level 3 · 20 gold", "Night 2 · level 4 · 30 gold", "Night 3 · level 5 · 40 gold"][clampi(index, 0, 2)]


func to_dict() -> Dictionary:
	return {
		"run_seed": run_seed, "night": night, "run_number": run_number, "start_level": start_level,
		"start_gold": start_gold, "castle_health": castle_health, "partner": String(partner),
		"night_effect": String(night_effect), "enemy_type": String(enemy_type), "auto_place": auto_place,
		"used_midnight": used_midnight.map(func(x: StringName) -> String: return String(x)),
		"used_night_effects": used_night_effects.map(func(x: StringName) -> String: return String(x)),
		"tutorial": tutorial, "difficulty_pm": difficulty_pm, "unlocked_units": Array(unlocked_units), "forced_tonight": Array(forced_tonight),
		"forced_shops": forced_shops.map(func(x: PackedStringArray) -> Array: return Array(x)),
		"night_pay": night_pay, "hired": Array(hired), "refugees": Array(refugees),
		"hang_out_units": Array(hang_out_units), "hang_out_copies": hang_out_copies, "partner_start_mana": partner_start_mana,
		"free_rerolls": free_rerolls, "gold_after_fight_1": gold_after_fight_1, "market_free_reroll": market_free_reroll,
		"level_up_half": level_up_half, "partner_2star_night": partner_2star_night,
		"enemy_health_pm": enemy_health_pm, "reroll_price": reroll_price, "drill_yard_pm": drill_yard_pm,
		"no_shop_before_big_fight": no_shop_before_big_fight,
		"bounty_allowed": bounty_allowed, "final_retry": final_retry, "boss_double_rule": boss_double_rule,
		"relic_stats": relic_stats, "relic_start_mana": relic_start_mana,
		"relic_less_castle_damage": relic_less_castle_damage,
		"relic_comrade_trait": String(relic_comrade_trait), "relic_comrade_cost": relic_comrade_cost,
		"relic_war_drums_trait": String(relic_war_drums_trait), "relic_war_drums_pm": relic_war_drums_pm,
		"relic_discount_trait": String(relic_discount_trait), "relic_discount": relic_discount, "relic_names": Array(relic_names),
		"relic_top_pm": relic_top_pm, "relic_rank_pm": relic_rank_pm, "relic_rank_max": relic_rank_max,
		"relic_crest_trait": String(relic_crest_trait), "relic_heal_x": relic_heal_x, "back_units": Array(back_units), "ask": ask, "formation": Array(formation), "relic_front_cut_pm": relic_front_cut_pm,
				"perk_name": perk_name, "perk_front_stat": perk_front_stat, "perk_front_pm": perk_front_pm,
		"perk_guard_below_pm": perk_guard_below_pm, "perk_guard_cut_pm": perk_guard_cut_pm,
		"perk_guard_ticks": perk_guard_ticks,
		"perk_back_stat": perk_back_stat, "perk_back_pm": perk_back_pm, "perk_start_mana": perk_start_mana,
		"perk_gold_per_win": perk_gold_per_win, "perk_ally_trait": String(perk_ally_trait),
		"perk_ally_stat": perk_ally_stat, "perk_ally_pm": perk_ally_pm, "leader_taunt": String(leader_taunt),
	}


static func from_dict(d: Dictionary) -> NightOptions:
	var o := NightOptions.new()
	o.run_seed = int(d.get("run_seed", 1))
	o.night = int(d.get("night", 1))
	o.run_number = int(d.get("run_number", 2))
	o.start_level = int(d.get("start_level", 3))
	o.start_gold = int(d.get("start_gold", 20))
	o.castle_health = int(d.get("castle_health", 40))
	o.partner = StringName(str(d.get("partner", "knight_commander")))
	o.night_effect = StringName(str(d.get("night_effect", "none")))
	o.enemy_type = StringName(str(d.get("enemy_type", "roll")))
	o.auto_place = bool(d.get("auto_place", true))
	for x: Variant in d.get("used_midnight", []):
		o.used_midnight.append(StringName(str(x)))
	for x: Variant in d.get("used_night_effects", []):
		o.used_night_effects.append(StringName(str(x)))
	o.tutorial = bool(d.get("tutorial", false))
	o.difficulty_pm = int(d.get("difficulty_pm", 1000))
	o.unlocked_units = PackedStringArray(d.get("unlocked_units", []))
	o.forced_tonight = PackedStringArray(d.get("forced_tonight", []))
	for x: Variant in d.get("forced_shops", []):
		o.forced_shops.append(PackedStringArray(x as Array))
	o.night_pay = int(d.get("night_pay", 0))
	o.hired = PackedStringArray(d.get("hired", []))
	o.refugees = PackedStringArray(d.get("refugees", []))
	o.hang_out_units = PackedStringArray(d.get("hang_out_units", []))
	o.hang_out_copies = int(d.get("hang_out_copies", 2))
	o.partner_start_mana = int(d.get("partner_start_mana", 0))
	o.free_rerolls = int(d.get("free_rerolls", 0))
	o.gold_after_fight_1 = int(d.get("gold_after_fight_1", 0))
	o.market_free_reroll = bool(d.get("market_free_reroll", false))
	o.level_up_half = bool(d.get("level_up_half", false))
	o.partner_2star_night = int(d.get("partner_2star_night", 0))
	o.enemy_health_pm = int(d.get("enemy_health_pm", 0))
	o.reroll_price = int(d.get("reroll_price", 0))
	o.drill_yard_pm = int(d.get("drill_yard_pm", 0))
	o.no_shop_before_big_fight = bool(d.get("no_shop_before_big_fight", false))
	o.bounty_allowed = bool(d.get("bounty_allowed", false))
	o.relic_comrade_trait = StringName(str(d.get("relic_comrade_trait", "")))
	o.relic_comrade_cost = int(d.get("relic_comrade_cost", 2))
	o.relic_war_drums_trait = StringName(str(d.get("relic_war_drums_trait", "")))
	o.relic_war_drums_pm = int(d.get("relic_war_drums_pm", 0))
	o.relic_discount_trait = StringName(str(d.get("relic_discount_trait", "")))
	o.relic_discount = int(d.get("relic_discount", 0))
	o.final_retry = bool(d.get("final_retry", true))
	o.boss_double_rule = bool(d.get("boss_double_rule", false))
	var rs: Dictionary = d.get("relic_stats", {})
	for k: Variant in rs:
		o.relic_stats[int(k)] = int(rs[k])
	o.relic_start_mana = int(d.get("relic_start_mana", 0))
	o.relic_less_castle_damage = int(d.get("relic_less_castle_damage", 0))
	o.relic_names = PackedStringArray(d.get("relic_names", []))
	o.relic_top_pm = int(d.get("relic_top_pm", 0))
	o.relic_rank_pm = int(d.get("relic_rank_pm", 0))
	o.relic_rank_max = int(d.get("relic_rank_max", 0))
	o.relic_crest_trait = StringName(str(d.get("relic_crest_trait", "")))
	o.relic_heal_x = int(d.get("relic_heal_x", 1))
	o.back_units = PackedStringArray(d.get("back_units", []))
	o.ask = int(d.get("ask", 0))
	o.formation = PackedStringArray(d.get("formation", []))
	o.relic_front_cut_pm = int(d.get("relic_front_cut_pm", 0))
	o.perk_name = str(d.get("perk_name", ""))
	o.perk_front_stat = int(d.get("perk_front_stat", 0))
	o.perk_front_pm = int(d.get("perk_front_pm", 0))
	o.perk_guard_below_pm = int(d.get("perk_guard_below_pm", 0))
	o.perk_guard_cut_pm = int(d.get("perk_guard_cut_pm", 0))
	o.perk_guard_ticks = int(d.get("perk_guard_ticks", 0))
	o.perk_back_stat = int(d.get("perk_back_stat", 0))
	o.perk_back_pm = int(d.get("perk_back_pm", 0))
	o.perk_start_mana = int(d.get("perk_start_mana", 0))
	o.perk_gold_per_win = int(d.get("perk_gold_per_win", 0))
	o.perk_ally_trait = StringName(str(d.get("perk_ally_trait", "")))
	o.perk_ally_stat = int(d.get("perk_ally_stat", 0))
	o.perk_ally_pm = int(d.get("perk_ally_pm", 0))
	o.leader_taunt = StringName(str(d.get("leader_taunt", "")))
	return o
