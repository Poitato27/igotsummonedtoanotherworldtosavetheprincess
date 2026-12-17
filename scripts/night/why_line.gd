## The why line after a fight (GDD §4) and her advice (GDD §7). On a loss: her advice if one of its 9 checks
## matches (first match wins; on for runs 1-5, then a setting), else the first match of rules 1-5. On a win:
## rule 6 (who did the most damage). Text only; one line per fight. Reads the night as it stands at the result.
class_name WhyLine
extends RefCounted

const FRONT_TANK: Array[StringName] = [&"knight", &"royal_guard"]


## {"who": her first name or "", "text": the line}.
static func line(ns: NightState, advice_on: bool) -> Dictionary:
	var r: FightResult = ns.last_result
	if r == null:
		return {}
	if r.won():
		var u: UnitData = ns.content.unit_by_id(r.top_player_unit)
		if u == null and ns.partner != null and ns.partner.id == r.top_player_unit:
			u = ns.partner
		if u == null or r.top_player_pm <= 0:
			return {}
		return {"who": "", "text": "%s did %d%% of your damage." % [u.first_name(), FixedMath.floor_div(r.top_player_pm + 5, 10)]}
	if advice_on and ns.partner != null:
		var a: String = advice(ns)
		if a != "":
			return {"who": ns.partner.first_name(), "text": a}
	return {"who": "", "text": rule_line(ns)}


## Rules 1-5 for a lost fight.
static func rule_line(ns: NightState) -> String:
	var r: FightResult = ns.last_result
	# 1. An enemy-type rule killed a unit.
	if ns.enemy_type != null and r.units_lost > 0:
		match String(ns.enemy_type.id):
			"ambushers":
				if r.first_fall_back:
					return "Their Ambushers jumped your back line."
			"raiders":
				if r.first_fall_tick >= 0 and r.first_fall_tick < 5 * ns.cfg.ticks_per_second:
					return "Their Raiders hit hard early."
	# 2. Your first unit fell in the first 3 s.
	if r.first_fall_tick >= 0 and r.first_fall_tick <= 3 * ns.cfg.ticks_per_second:
		var u: UnitData = _unit(ns, r.first_fall_unit)
		if u != null:
			return "%s fell first. Your front line was too thin." % u.first_name()
	# 3. One enemy did 40%+ of the damage.
	if r.top_enemy_pm >= 400 and r.top_enemy_name != "":
		return "Their %s did most of the damage." % r.top_enemy_name
	# 4. A trait was 1 short.
	var t: TraitData = one_short(ns)
	if t != null:
		return "The %s banner needed 1 more unit." % t.display_name
	return "Their team was stronger this fight."


## Her advice: the first of her 9 checks that matches ("" if none or not written).
static func advice(ns: NightState) -> String:
	var p: UnitData = ns.partner
	if p == null:
		return ""
	var r: FightResult = ns.last_result
	var fight_no: int = ns.results.size()
	var counts: Dictionary[StringName, int] = ns.trait_counts()
	# 1. no Knight or Royal Guard in the front row
	var tank: bool = false
	for h: int in ns.board:
		if FixedMath.floor_div(h, Hex.COLS) == Hex.PLAYER_FIRST_ROW:
			for tid: StringName in FRONT_TANK:
				if ns.board[h].data.has_trait(tid):
					tank = true
	if not tank:
		return _say(p, "no_front_tank", {})
	# 2. your back line died first
	if r.first_fall_back:
		return _say(p, "backline_first", {})
	# 3. 30+ gold and level below (fight ÷ 2) + 3, while Level Up is on
	if ns.gold >= 30 and ns.level() < FixedMath.floor_div(fight_no, 2) + 3 and ns.level_ups_allowed() > 0:
		return _say(p, "level_up", {})
	# 4. a trait 1 unit from its next bonus
	var t: TraitData = one_short(ns)
	if t != null:
		return _say(p, "trait_one_short", {"trait": t.display_name})
	# 5. 2 copies of a unit (a 3rd makes 2★)
	for u: UnitData in ns.content.units:
		if ns.owned_count(u.id, 1) == 2:
			return _say(p, "two_copies", {"unit": u.first_name()})
	# 6. 30+ gold unspent at fight 4+
	if ns.gold >= 30 and fight_no >= 4:
		return _say(p, "gold_unspent", {})
	# 7. the bench holds a unit that would add a trait bonus
	var on_board: Dictionary[StringName, bool] = {}
	for h: int in ns.board:
		on_board[ns.board[h].data.id] = true
	for b: OwnedUnit in ns.bench:
		if b == null or on_board.has(b.data.id):
			continue
		for tr: TraitData in b.data.traits():
			var c: int = counts.get(tr.id, 0)
			if _next_tier(tr, c) == c + 1:
				return _say(p, "bench_trait", {"unit": b.data.first_name(), "trait": tr.display_name})
	# 8. tonight's buffed trait has 0 units on the field
	if ns.night_effect != null and ns.night_effect.buff_trait != &"" and counts.get(ns.night_effect.buff_trait, 0) == 0:
		var bt: TraitData = ns.content.trait_by_id(ns.night_effect.buff_trait)
		if bt != null:
			return _say(p, "buffed_empty", {"trait": bt.display_name})
	# 9. enemy type tip
	if ns.enemy_type != null:
		return _say(p, "enemy_%s" % ns.enemy_type.id, {})
	return ""


## The trait with the most units that is 1 short of its next step (ties: listed first). null if none.
static func one_short(ns: NightState) -> TraitData:
	var counts: Dictionary[StringName, int] = ns.trait_counts()
	var best: TraitData = null
	var n: int = 0
	for t: TraitData in ns.content.traits:
		var c: int = counts.get(t.id, 0)
		if c > 0 and _next_tier(t, c) == c + 1 and c > n:
			best = t
			n = c
	return best


static func _next_tier(t: TraitData, c: int) -> int:
	for x: int in t.tiers:
		if x > c:
			return x
	return -1


static func _unit(ns: NightState, id: StringName) -> UnitData:
	if ns.partner != null and ns.partner.id == id:
		return ns.partner
	return ns.content.unit_by_id(id)


static func _say(p: UnitData, check: String, fill: Dictionary) -> String:
	for row: Dictionary in WritingTable.rows("advice.csv"):
		if str(row.get("unit", "")) == String(p.id) and str(row.get("check", "")) == check:
			var t: String = str(row.get("text", ""))
			for k: String in fill:
				t = t.replace("{%s}" % k, str(fill[k]))
			return t
	return ""
