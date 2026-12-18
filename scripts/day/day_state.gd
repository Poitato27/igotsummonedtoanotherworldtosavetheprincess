## One day (GDD §5): dawn -> dawn card -> a random event (from run 3) -> day shop -> Start Night.
## Pure logic, no Nodes. Nothing changes the run until Start Night, so every buy can be undone until
## then, and a saved day comes back by replaying its action list (`actions`).
##
## Day N comes before night N (no day 1 on run 1).
class_name DayState
extends RefCounted

enum Tab { CASTLE, UNITS }

const ROW_HEAL: String = "heal"
const ROW_SCOUT: String = "scout"

var run: RunState
var content: ContentSet
var dc: DayContent
var dcfg: DayConfig

var day: int = 2
## Chapel healing done at dawn (counted in castle_now()).
var dawn_healed: int = 0
## A preview of tonight with no day buys: Night Effect, enemy type, tonight's units and every wave.
var preview: NightState
var night_effect: NightEffectData
var enemy_type: EnemyTypeData
## Tonight's units as picked at dawn (before Hang Out adds anyone).
var dawn_units: Array[UnitData] = []

## Today's event (null if none) and its answer (-1 = not answered yet, 0 = option A, 1 = option B).
var event: DayEventData
var event_choice: int = -1
var event_text: Dictionary = {}
var event_result: String = ""
var _event_gold: int = 0
var _event_level: int = 0
var _event_hired: PackedStringArray = PackedStringArray()
var _traitor_bad: bool = false
var _quiet_gold: int = 0
var _quiet_rerolls: int = 0
var _friend_rested: bool = false
var _event_bond: int = 0

## Day-shop buys in order: {"row": key, "locked": bool}.
var buys: Array[Dictionary] = []
## Every action, for saving: {"a": "event", "c": n} / {"a": "buy", "row": key} / {"a": "undo", "row": key}.
var actions: Array[Dictionary] = []
var last_message: String = ""


func _init(p_run: RunState) -> void:
	run = p_run
	content = run.content
	dc = run.day_content
	dcfg = dc.config
	day = run.night
	assert(run.phase == RunState.Phase.DAY)
	# 1. Dawn: Chapel healing (bought on an earlier day).
	dawn_healed = mini(run.dawn_heal(), run.castle_max - run.castle_health)
	# 2. Tonight, as the dawn card shows it.
	_make_preview(run.night_options())
	# 3. A random event (from run 3, days 2-4, 50%).
	event = _roll_event()
	if event != null:
		event_text = _event_words(event)


# ================================================================ queries

func partner() -> UnitData:
	return content.unit_by_id(run.partner)


## Gold now: the run's purse (with the coffers back at dawn) minus event costs and every buy still standing.
func gold_now() -> int:
	return run.purse() - _event_gold - spent()


func spent() -> int:
	var t: int = 0
	for i: int in buys.size():
		t += _price_at(i)
	return t


func castle_now() -> int:
	var extra: int = dcfg.breach_heal_amount - dcfg.heal_amount if breached() and heals() > 0 else 0
	return mini(run.castle_max, run.castle_health + dawn_healed + heals() * dcfg.heal_amount + extra)


## Breached at dawn (GDD §3): the first Heal is ◉3 for +8 and the partner is Rested for free, all day.
func breached() -> bool:
	return run.dawn_state == CastleState.State.BREACHED and run.night > 1


## Heal Castle price for the n-th heal today (0 = first).
func heal_price(n: int) -> int:
	if breached() and n == 0:
		return dcfg.breach_heal_price
	return run.heal_prices()[mini(n, run.heal_prices().size() - 1)]


func count(kind: String) -> int:
	var n: int = 0
	for b: Dictionary in buys:
		if _kind(b["row"]) == kind:
			n += 1
	return n


func bought(row: String) -> int:
	var n: int = 0
	for b: Dictionary in buys:
		if b["row"] == row:
			n += 1
	return n


func heals() -> int:
	return bought(ROW_HEAL)


func scouted() -> bool:
	return bought(ROW_SCOUT) > 0


func building_levels_today() -> Dictionary:
	var out: Dictionary = {}
	for b: Dictionary in buys:
		if _kind(b["row"]) == "b":
			var id: StringName = StringName(_target(b["row"]))
			out[id] = int(out.get(id, 0)) + 1
	return out


func hired_today() -> PackedStringArray:
	var out := PackedStringArray()
	for b: Dictionary in buys:
		if _kind(b["row"]) == "hire":
			out.append(_target(b["row"]))
	return out


func hang_outs_today() -> PackedStringArray:
	var out := PackedStringArray()
	for b: Dictionary in buys:
		if _kind(b["row"]) == "hang":
			out.append(_target(b["row"]))
	return out


func event_pending() -> bool:
	return event != null and event_choice < 0


func is_rested() -> bool:
	return _friend_rested or breached() or hang_outs_today().has(String(run.partner))


## Tonight's shop units: your whole company except the partner (GDD §4). A Hang Out adds copies, not units.
func tonight_units() -> Array[UnitData]:
	return dawn_units.duplicate()


## Non-partner Hang Outs today: each has +2 copies in the shop tonight (GDD §5).
func hang_out_copy_units() -> PackedStringArray:
	var out := PackedStringArray()
	for id: String in hang_outs_today():
		if StringName(id) != run.partner:
			out.append(id)
	return out


## War Chest (GDD §3): what you carry into tonight, and what stays in the castle coffers.
func carry() -> int:
	var g: int = gold_now()
	return mini(g, dcfg.war_chest) if war_chest_capped() else g


func stays_home() -> int:
	return gold_now() - carry()


## The cap is on days 1-3; day 4 only if war_chest_day4 is on.
func war_chest_capped() -> bool:
	return dcfg.war_chest > 0 and (day < RunState.NIGHTS or dcfg.war_chest_day4)


## Pending bond for a unit from today (Hang Outs and partner events), before the caps.
func pending_bond(id: StringName) -> int:
	var t: int = 0
	for h: String in hang_outs_today():
		if StringName(h) == id:
			t += dcfg.hang_out_bond
	if id == run.partner:
		t += _event_bond
	return t


## Bond the unit will have after today (with the caps).
func bond_after_today(u: UnitData) -> int:
	return run.bond_total(u.id) + mini(pending_bond(u.id), run.bond_room(u))


# ================================================================ the rows of the day shop

## One shop row for the screen: {row, tab, title, price, can_buy, why_not, tonight, bought, can_undo, ...}.
func castle_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: BuildingData in dc.buildings:
		if b.needs_unlock and not run.is_open(b.id):
			continue   # Market: hidden until unlocked (GDD §6)
		out.append(_building_row(b))
	out.append(_row(ROW_HEAL))
	return out


## Units tab. `all_units` = the "All" filter (Hang Out with anyone); else tonight's units only.
func unit_rows(all_units: bool) -> Array[Dictionary]:
	var list: Array[UnitData] = []
	var p: UnitData = partner()
	if p != null:
		list.append(p)
	var tonight: Array[UnitData] = tonight_units()
	var rest: Array[UnitData] = run.unit_pool() if all_units else tonight
	var buffed: StringName = night_effect.buff_trait if night_effect != null else &""
	rest = rest.filter(func(u: UnitData) -> bool: return u != p)
	# Sorted by the buffed trait, then the partner's traits, then cost (GDD §5).
	rest.sort_custom(func(a: UnitData, b: UnitData) -> bool:
		var ka: int = _sort_key(a, buffed, p)
		var kb: int = _sort_key(b, buffed, p)
		if ka != kb:
			return ka < kb
		return a.cost < b.cost or (a.cost == b.cost and String(a.id) < String(b.id)))
	list.append_array(rest)
	var out: Array[Dictionary] = []
	for u: UnitData in list:
		out.append(_unit_row(u, tonight.has(u)))
	return out


func _sort_key(u: UnitData, buffed: StringName, p: UnitData) -> int:
	if buffed != &"" and u.has_trait(buffed):
		return 0
	if p != null:
		for t: TraitData in p.traits():
			if u.has_trait(t.id):
				return 1
	return 2


func _building_row(b: BuildingData) -> Dictionary:
	var key: String = "b:" + String(b.id)
	var lv: int = run.level_of(b.id)
	var today: int = bought(key)
	var next: int = lv + 1
	var d: Dictionary = {"row": key, "tab": Tab.CASTLE, "title": b.display_name, "icon": b.icon, "level": lv + today,
		"max_level": b.max_level(), "bought": today, "can_undo": _can_undo(key)}
	if lv >= b.max_level():
		d["price"] = 0
		d["can_buy"] = false
		d["why_not"] = "Max level"
		d["tonight"] = "Tonight: " + b.level_text[lv - 1].trim_prefix("Tonight: ") if lv >= 1 else ""
		return d
	d["price"] = _building_price(b, building_levels_today().size()) if today == 0 else 0
	if today > 0:
		d["can_buy"] = false
		d["why_not"] = "1 level a day"
		d["tonight"] = b.level_text[next - 1]
		return d
	d["tonight"] = b.level_text[next - 1]
	var why: String = ""
	if b.effect == BuildingData.Effect.START_LEVEL and run.start_level(building_levels_today()) >= dcfg.max_start_level:
		why = "Start level is already 7"
	elif gold_now() < d["price"]:
		why = "Not enough gold"
	d["can_buy"] = why == ""
	d["why_not"] = why
	return d


func _row(key: String) -> Dictionary:
	var d: Dictionary = {"row": key, "tab": Tab.CASTLE, "bought": bought(key), "can_undo": _can_undo(key)}
	var why: String = ""
	if key == ROW_HEAL:
		var n: int = heals()
		d["title"] = "Heal Castle"
		d["icon"] = "castle"
		d["price"] = heal_price(n)
		var amount: int = dcfg.breach_heal_amount if breached() and n == 0 else dcfg.heal_amount
		d["tonight"] = "Tonight: start with %d castle health (+%d)" % [mini(run.castle_max, castle_now() + amount), amount] if castle_now() < run.castle_max else "Tonight: the castle is at full health"
		if n >= run.heal_prices().size():
			why = "2 a day"
		elif castle_now() >= run.castle_max:
			why = "Castle health is full"
	else:
		d["title"] = "Scout"
		d["icon"] = "info"
		d["price"] = scout_price()
		d["tonight"] = "Tonight: see every wave, big fight too"
		if scouted():
			why = "Done today"
	if why == "" and gold_now() < d["price"]:
		why = "Not enough gold"
	d["can_buy"] = why == ""
	d["why_not"] = why
	return d


func _unit_row(u: UnitData, in_tonight: bool) -> Dictionary:
	var is_partner: bool = u.id == run.partner
	var d: Dictionary = {"unit": u, "tab": Tab.UNITS, "partner": is_partner, "in_tonight": in_tonight or is_partner,
		"bond": bond_after_today(u), "bond_text": BondRules.bar_text(dcfg, u, bond_after_today(u)) + " · " + BondRules.run_text(dcfg, run.bond_this_run(u.id) + pending_bond(u.id)),
		"full_for_run": run.bond_this_run(u.id) + pending_bond(u.id) >= dcfg.bond_cap_per_run,
		"bar_full": BondRules.bar_full(dcfg, u, bond_after_today(u))}
	# Hire (A, from run 2): a 2★ copy of a 1-2 cost unit on tonight's bench (3-cost with Hiring Sergeant).
	var hk: String = "hire:" + String(u.id)
	d["hire_row"] = hk
	d["hire_bought"] = bought(hk)
	d["hire_undo"] = _can_undo(hk)
	if is_partner or not in_tonight or u.cost > hire_max_cost() or not hire_on():
		d["hire_price"] = -1
		d["hire_ok"] = false
		d["hire_why"] = "Your partner is always with you" if is_partner else ("Hire opens on run 2" if not hire_on() else ("Not in tonight's units" if not in_tonight else "Only 1-%d cost units" % hire_max_cost()))
	else:
		var n: int = count("hire")
		d["hire_price"] = hire_price(u)
		var why: String = ""
		if n >= dcfg.hire_limit:
			why = "1 Hire a day"
		elif gold_now() < d["hire_price"]:
			why = "Not enough gold"
		d["hire_ok"] = why == ""
		d["hire_why"] = why
	# Hang Out (Y): any unlocked unit, not the same unit twice a day.
	var gk: String = "hang:" + String(u.id)
	d["hang_row"] = gk
	d["hang_bought"] = bought(gk)
	d["hang_undo"] = _can_undo(gk)
	var hn: int = count("hang")
	d["hang_price"] = dcfg.hang_out_prices[mini(hn, dcfg.hang_out_prices.size() - 1)]
	var hwhy: String = ""
	var no_bond: bool = run.bond_room(u) - mini(pending_bond(u.id), run.bond_room(u)) <= 0
	if bought(gk) > 0:
		hwhy = "Done today"
	elif hn >= dcfg.hang_out_prices.size():
		hwhy = "2 Hang Outs a day"
	elif is_partner and no_bond and is_rested():
		hwhy = "Full bond this run and already Rested"
	elif gold_now() < d["hang_price"]:
		hwhy = "Not enough gold"
	d["hang_ok"] = hwhy == ""
	d["hang_why"] = hwhy
	d["tonight"] = _unit_tonight_text(u, is_partner, in_tonight, no_bond)
	return d


func _unit_tonight_text(u: UnitData, is_partner: bool, in_tonight: bool, no_bond: bool) -> String:
	var bond: String = "No bond today" if no_bond else "+%d bond" % dcfg.hang_out_bond
	if is_partner:
		if breached():
			return "Rested: free tonight (Breach). Hang Out gives %s" % bond
		if _friend_rested:
			return "Tonight: Hang Out gives %s (already Rested)" % bond
		return "Tonight: Hang Out = %s, Rested (+%d mana)" % [bond, dcfg.rested_mana]
	return "Tonight: Hang Out = %s, %d more in the shop" % [bond, dcfg.hang_out_copies]


# ================================================================ actions

## Answer today's event: 0 = option A, 1 = option B.
func choose_event(choice: int) -> bool:
	if not event_pending():
		return _fail("No event to answer")
	var price: int = event.price if choice == 0 else 0
	if gold_now() < price:
		return _fail("Not enough gold")
	event_choice = choice
	_apply_event(choice)
	actions.append({"a": "event", "c": choice})
	return true


## Buy one row (a building level, Heal Castle, Scout, Hire:<id>, Hang:<id>).
func buy(row: String) -> bool:
	if event_pending():
		return _fail("Answer the event first")
	var info: Dictionary = row_info(row)
	if info.is_empty():
		return _fail("Nothing to buy")
	if not bool(info.get("ok", false)):
		return _fail(str(info.get("why", "Can't buy")))
	var locked: bool = false
	if _kind(row) == "hang":
		var u: UnitData = content.unit_by_id(StringName(_target(row)))
		var before: int = bond_after_today(u)
		var after: int = run.bond_total(u.id) + mini(pending_bond(u.id) + dcfg.hang_out_bond, run.bond_room(u))
		locked = BondRules.open_stage(dcfg, u, after, run.heart3_done.has(u.id), run.heart5_done.has(u.id)) > BondRules.open_stage(dcfg, u, before, run.heart3_done.has(u.id), run.heart5_done.has(u.id))
	buys.append({"row": row, "locked": locked})
	actions.append({"a": "buy", "row": row})
	return true


## Undo the last buy on a row (B). Gives back what it cost; a 2nd buy of the same kind drops to the 1st price.
func undo(row: String) -> bool:
	if not _can_undo(row):
		return _fail("Nothing to undo here" if bought(row) == 0 else "It filled a step: no undo")
	for i: int in range(buys.size() - 1, -1, -1):
		if buys[i]["row"] == row:
			buys.remove_at(i)
			break
	actions.append({"a": "undo", "row": row})
	return true


## The buy state of a row: {ok, why, price} (empty if the row doesn't exist).
func row_info(row: String) -> Dictionary:
	match _kind(row):
		"b":
			var b: BuildingData = dc.building(StringName(_target(row)))
			if b == null or (b.needs_unlock and not run.is_open(b.id)):
				return {}
			var r: Dictionary = _building_row(b)
			return {"ok": r["can_buy"], "why": r["why_not"], "price": r["price"]}
		"heal", "scout":
			var r2: Dictionary = _row(row)
			return {"ok": r2["can_buy"], "why": r2["why_not"], "price": r2["price"]}
		"hire", "hang":
			var u: UnitData = content.unit_by_id(StringName(_target(row)))
			if u == null:
				return {}
			var r3: Dictionary = _unit_row(u, tonight_units().has(u))
			var k: String = _kind(row)
			return {"ok": r3[k + "_ok"], "why": r3[k + "_why"], "price": r3[k + "_price"]}
	return {}


## Press Start Night: the day's buys happen for real. Returns the options for tonight's NightState.
func start_night() -> NightOptions:
	assert(not event_pending())
	var o: NightOptions = night_options()
	var where: String = "day %d" % day
	# Gold log: one line per buy (GDD §3), the event first.
	if _event_gold > 0:
		run.gold_log.append([String(event.id), -_event_gold, where])
	for i: int in buys.size():
		run.gold_log.append([_log_name(buys[i]["row"]), -_price_at(i), where])
	var home: int = stays_home()
	run.gold = carry()
	run.coffers = home
	for id: Variant in building_levels_today():
		run.buildings[id] = run.level_of(id) + int(building_levels_today()[id])
	run.castle_health = castle_now()
	# Bond: partner events, then Hang Outs.
	var p: UnitData = partner()
	if p != null and _event_bond > 0:
		run.add_bond(p, _event_bond, where)
	for id: String in hang_outs_today():
		var u: UnitData = content.unit_by_id(StringName(id))
		if u != null:
			run.add_bond(u, dcfg.hang_out_bond, where)
	if event != null:
		run.used_events.append(event.id)
		if event.kind == DayEventData.Kind.QUIET_WORD and _event_bond > 0 and night_effect != null:
			run.worry_log.append(String(night_effect.id))
	run.phase = RunState.Phase.NIGHT
	run.night_opts = o.to_dict()
	return o


## Tonight's options with today's buys in (what Start Night will use).
func night_options() -> NightOptions:
	var o: NightOptions = run.night_options()
	var levels: Dictionary = building_levels_today()
	o.start_level = run.start_level(levels, _event_level)
	o.night_pay = run.night_pay(levels)
	o.market_free_reroll = run.market_on(levels)
	o.start_gold = carry()
	o.castle_health = castle_now()
	o.night_effect = night_effect.id if night_effect != null else NightOptions.NONE
	o.enemy_type = enemy_type.id
	o.hired = hired_today()
	o.refugees = PackedStringArray(_event_hired)
	o.hang_out_units = hang_out_copy_units()
	o.hang_out_copies = dcfg.hang_out_copies
	o.partner_start_mana = dcfg.rested_mana if is_rested() else 0
	o.free_rerolls = _quiet_rerolls
	o.gold_after_fight_1 = _quiet_gold
	o.no_shop_before_big_fight = _traitor_bad
	return o


## Every wave tonight (Scout): one line per fight.
func scout_lines() -> PackedStringArray:
	var out := PackedStringArray()
	for f: int in preview.waves.size():
		var names: Dictionary[String, int] = {}
		var order: PackedStringArray = PackedStringArray()
		for pl: UnitPlacement in preview.waves[f]:
			var n: String = pl.data.display_name + ("" if pl.star <= 1 else " %d★" % pl.star)
			if not names.has(n):
				order.append(n)
			names[n] = names.get(n, 0) + 1
		var parts := PackedStringArray()
		for n: String in order:
			parts.append(("%d× %s" % [names[n], n]) if names[n] > 1 else n)
		var label: String = "Big fight" if f == preview.waves.size() - 1 else "Fight %d" % (f + 1)
		out.append("%s: %s" % [label, ", ".join(parts)])
	return out


## The dawn card (GDD §5 step 2).
func dawn_card() -> Dictionary:
	var d: Dictionary = {"night": run.night, "day": day}
	if night_effect != null:
		var w: Dictionary = WritingTable.find("night_effects.csv", "id", String(night_effect.id))
		d["effect"] = night_effect.display_name
		d["effect_text"] = str(w.get("flavor", ""))
		d["effect_buff"] = str(w.get("buff", ""))
	else:
		d["effect"] = "No Night Effect"
		d["effect_text"] = "A quiet sky tonight."
	d["enemies"] = enemy_type.display_name if enemy_type != null else ""
	d["last_night"] = run.castle_lost_last_night
	d["castle_state"] = CastleState.STATE_NAMES[run.dawn_state]
	d["breach"] = breached()
	d["healed"] = dawn_healed
	var hearts := PackedStringArray()
	for s: Dictionary in run.bond_steps:
		var u: UnitData = content.unit_by_id(StringName(s["unit"]))
		if u != null and BondRules.uses_hearts(dcfg, u) and str(s["where"]) == "night %d" % (run.night - 1):
			hearts.append("New in the Gallery: %s ♥%d" % [u.first_name(), int(s["stage"])])
	d["hearts"] = hearts
	d["dawn_line"] = dawn_line()
	return d


## The partner's dawn line (writing/voiced_lines.csv, a copy of tools/voice/lines.csv: dawn_a for hearts 0-1, dawn_b for 2-3, dawn_c for 4-5).
func dawn_line() -> Dictionary:
	var p: UnitData = partner()
	if p == null:
		return {}
	# Her dawn line reacts to last night first (GDD §7).
	var react: String = PartnerLines.reacting_dawn_key(run, breached())
	if react != "":
		var v: Dictionary = PartnerLines.voiced(p.id, react)
		if not v.is_empty():
			v["name"] = p.first_name()
			return v
	var hearts: int = BondRules.stage(dcfg, p, run.bond_total(p.id))
	var set: String = "a" if hearts <= 1 else ("b" if hearts <= 3 else "c")
	var speaker: String = String(p.id).to_upper()
	var k: int = 1 + (run.run_seed + day) % 3
	var row: Dictionary = {}
	for r: Dictionary in WritingTable.rows("voiced_lines.csv"):
		if r.get("speaker", "") == speaker and r.get("key", "") == "dawn_%s_%d" % [set, k]:
			row = r
	if row.is_empty():
		return {}
	return {"speaker": speaker, "key": row["key"], "text": row["text"], "name": p.first_name()}


# ================================================================ save

func to_dict() -> Dictionary:
	return {"actions": actions}


## Rebuilds a day from the run as it was at dawn plus the saved actions.
static func restore(p_run: RunState, d: Dictionary) -> DayState:
	var s := DayState.new(p_run)
	for a: Variant in d.get("actions", []):
		var x: Dictionary = a
		match str(x.get("a", "")):
			"event":
				s.choose_event(int(x.get("c", 1)))
			"buy":
				s.buy(str(x.get("row", "")))
			"undo":
				s.undo(str(x.get("row", "")))
	return s


# ================================================================ events

func _roll_event() -> DayEventData:
	if not run.features().has_events(run.effective_run()):
		return null
	if day < dcfg.event_first_day or day > dcfg.event_last_day:
		return null
	var rng: Pcg32 = RngStreams.make(run.run_seed, RngStreams.Stream.EVENTS, day, 0)
	if rng.bounded(1000) >= dcfg.event_chance_pm:
		return null
	var legal: Array[DayEventData] = legal_events()
	if legal.is_empty():
		return null
	return legal[rng.bounded(legal.size())]


## Events that can happen today: each once a run, and never one whose option would do nothing.
func legal_events() -> Array[DayEventData]:
	var out: Array[DayEventData] = []
	for e: DayEventData in dc.events:
		if e.enabled and not run.used_events.has(e.id) and day >= e.from_day and _event_does_something(e):
			out.append(e)
	return out


func _event_does_something(e: DayEventData) -> bool:
	var p: UnitData = partner()
	match e.kind:
		DayEventData.Kind.TRAVELLING_MERCHANT:
			return run.start_level() < dcfg.max_start_level
		DayEventData.Kind.REFUGEES:
			return not _refugee_choices().is_empty()
		DayEventData.Kind.TRAITOR:
			return true
		DayEventData.Kind.ENVOY:
			return not _other_night_effects().is_empty()
		DayEventData.Kind.QUIET_WORD:
			return p != null and night_effect != null and not _quiet_word_row().is_empty()
		DayEventData.Kind.OLD_FRIEND:
			return p != null and run.bond_total(p.id) >= e.min_partner_bond and not WritingTable.find("old_friends.csv", "unit", String(p.id)).is_empty()
	return false


func _refugee_choices() -> Array[UnitData]:
	var out: Array[UnitData] = []
	for u: UnitData in dawn_units:
		if u.cost == 2:
			out.append(u)
	return out


func _other_night_effects() -> Array[NightEffectData]:
	var o: NightOptions = run.night_options()
	var legal: Array[NightEffectData] = NightState.legal_night_effects(content, o, partner())
	if night_effect != null:
		legal = legal.filter(func(e: NightEffectData) -> bool: return e.id != night_effect.id)
	return legal


func _quiet_word_row() -> Dictionary:
	if night_effect == null:
		return {}
	return WritingTable.find("quiet_word.csv", "key", "qw_%s_%s" % [run.partner, night_effect.id])


## The event card's words with {partner}, {friend}, {reply_a}, {reply_b} filled in.
func _event_words(e: DayEventData) -> Dictionary:
	var w: Dictionary = WritingTable.find("events.csv", "key", String(e.id)).duplicate()
	var p: UnitData = partner()
	var fill: Dictionary = {"{partner}": p.first_name() if p != null else "your partner"}
	if e.kind == DayEventData.Kind.QUIET_WORD:
		var q: Dictionary = _quiet_word_row()
		fill["{reply_a}"] = str(q.get("reply_a", ""))
		fill["{reply_b}"] = str(q.get("reply_b", ""))
		w["worry"] = str(q.get("worry", ""))
		w["answer_a"] = str(q.get("answer_a", ""))
		w["answer_b"] = str(q.get("answer_b", ""))
	if e.kind == DayEventData.Kind.OLD_FRIEND and p != null:
		var f: Dictionary = WritingTable.find("old_friends.csv", "unit", String(p.id))
		fill["{friend}"] = str(f.get("friend_name", "an old friend"))
		w["text"] = str(f.get("card_text", w.get("text", "")))
	# The price on option A always comes from the data (writing may lag behind a balance change).
	if e.price > 0:
		var a: String = str(w.get("option_a", ""))
		var colon: int = a.find(":")
		w["option_a"] = "Pay ◉%d%s" % [e.price, a.substr(colon) if colon >= 0 else ""]
	for k: Variant in w:
		var t: String = str(w[k])
		for f2: String in fill:
			t = t.replace(f2, str(fill[f2]))
		w[k] = t
	return w


func _apply_event(choice: int) -> void:
	var rng: Pcg32 = RngStreams.make(run.run_seed, RngStreams.Stream.EVENTS, day, 1)
	event_result = str(event_text.get("result_a" if choice == 0 else "result_b", ""))
	match event.kind:
		DayEventData.Kind.TRAVELLING_MERCHANT:
			if choice == 0:
				_event_gold = event.price
				_event_level = 1
		DayEventData.Kind.REFUGEES:
			if choice == 0:
				_event_gold = event.price
				var list: Array[UnitData] = _refugee_choices()
				var u: UnitData = list[rng.bounded(list.size())]
				_event_hired.append(String(u.id))
				event_result += " (%s)" % u.display_name
		DayEventData.Kind.TRAITOR:
			if choice == 0:
				_event_gold = event.price
			else:
				_traitor_bad = rng.bounded(1000) < dcfg.traitor_risk_pm
		DayEventData.Kind.ENVOY:
			if choice == 0:
				_event_gold = event.price
				_reroll_night_effect(rng)
				event_result += " Tonight: %s." % (night_effect.display_name if night_effect != null else "no Night Effect")
		DayEventData.Kind.QUIET_WORD:
			_event_bond = dcfg.event_bond
			event_result = str(event_text.get("answer_a" if choice == 0 else "answer_b", "")) + "  " + event_result
			if choice == 0:
				_quiet_gold = dcfg.quiet_word_gold
			else:
				_quiet_rerolls = dcfg.quiet_word_rerolls
		DayEventData.Kind.OLD_FRIEND:
			_event_bond = dcfg.event_bond
			_friend_rested = true


## Envoy: a different legal Night Effect; tonight's units and the enemy type reroll too if needed.
func _reroll_night_effect(rng: Pcg32) -> void:
	var others: Array[NightEffectData] = _other_night_effects()
	var ne: NightEffectData = others[rng.bounded(others.size())]
	var o: NightOptions = run.night_options()
	o.night_effect = ne.id
	if enemy_type != null and not enemy_type.counter_tags.has(ne.buff_trait):
		o.enemy_type = enemy_type.id
	_make_preview(o)


func _make_preview(o: NightOptions) -> void:
	preview = NightState.new(content, o)
	night_effect = preview.night_effect
	enemy_type = preview.enemy_type
	dawn_units = preview.tonight.duplicate()


# ================================================================ helpers

## Hire (GDD §5): 3 x cost + 2 for a 2★ (◉5 / ◉8; ◉11 for a 3-cost with Hiring Sergeant).
func hire_price(u: UnitData) -> int:
	return 3 * u.cost + dcfg.hire_extra


func hire_on() -> bool:
	return run.effective_run() >= run.features().hire_from


## 1-2 cost; 3 with the Hiring Sergeant relic.
func hire_max_cost() -> int:
	return dcfg.hire_max_cost + (1 if run.has_relic_kind(RelicData.Kind.HIRING_SERGEANT) else 0)


## Scout (cut for 1.0): free with the Spymaster starting perk.
func scout_price() -> int:
	return 0 if run.has_perk(StartingPerkData.Kind.FREE_SCOUT_GOLD) else dcfg.scout_price


## A building's next level price; Master Builder halves the run's first 2 building levels (rounded down).
## `earlier` = building buys before this one today.
func _building_price(b: BuildingData, earlier: int) -> int:
	var p: int = b.price_for(run.level_of(b.id) + 1)
	if run.has_perk(StartingPerkData.Kind.HALF_FIRST_BUILDING) and earlier + _run_building_levels() < maxi(1, run.starting_perk.value):
		p = p >> 1
	return p


func _run_building_levels() -> int:
	var t: int = 0
	for id: StringName in run.buildings:
		t += run.buildings[id]
	return t


## Price of buy i: the nth buy of a kind pays the nth price (so undoing the 1st drops the 2nd to the 1st price).
func _price_at(i: int) -> int:
	var row: String = buys[i]["row"]
	var kind: String = _kind(row)
	var n: int = 0
	for j: int in i:
		if _kind(buys[j]["row"]) == kind:
			n += 1
	match kind:
		"b":
			var b: BuildingData = dc.building(StringName(_target(row)))
			return _building_price(b, n)
		"heal":
			return heal_price(n)
		"scout":
			return scout_price()
		"hire":
			return hire_price(content.unit_by_id(StringName(_target(row))))
		"hang":
			return dcfg.hang_out_prices[mini(n, dcfg.hang_out_prices.size() - 1)]
	return 0


func _can_undo(row: String) -> bool:
	for i: int in range(buys.size() - 1, -1, -1):
		if buys[i]["row"] == row:
			return not bool(buys[i]["locked"])
	return false


func _log_name(row: String) -> String:
	match _kind(row):
		"b":
			var b: BuildingData = dc.building(StringName(_target(row)))
			return "%s level %d" % [b.display_name, run.level_of(b.id) + 1]
		"heal":
			return "Heal Castle"
		"scout":
			return "Scout"
		"hire":
			return "Hire " + content.unit_by_id(StringName(_target(row))).first_name()
		"hang":
			return "Hang Out " + content.unit_by_id(StringName(_target(row))).first_name()
	return row


static func _kind(row: String) -> String:
	var c: int = row.find(":")
	return row.substr(0, c) if c >= 0 else row


static func _target(row: String) -> String:
	var c: int = row.find(":")
	return row.substr(c + 1) if c >= 0 else ""


func _fail(msg: String) -> bool:
	last_message = msg
	return false
