## The building buys of the day (GDD section 6): which ones you can use, their prices, waits and the
## power-buy surcharge, buying them, and what they do to tonight's fights and shops.
## The state lives in RunState (buildings, bought, ready_night, tonight ...); this holds the rules.
class_name CastleBuys
extends RefCounted

## Power buys: the 3rd one in a day costs 5 more, the 4th 10 more, the 5th 15 more (and so on).
## The numbers live in data/config/economy.tres (EconomyConfig); these names are kept for the screens.
static var SURCHARGE_FROM: int = EconomyConfig.main().surcharge_from
static var SAVINGS_GOLD: int = EconomyConfig.main().savings_gold
## Start mana that fills any unit's bar (the sim casts as soon as mana reaches the unit's max).
const BATTLE_PLAN_MANA: int = 1000
## Barracks level 3: free guards you pick 1 from.
const GUARD_CHOICES: int = 3


static func surcharge(power_bought_today: int) -> int:
	var e: EconomyConfig = EconomyConfig.main()
	var n: int = power_bought_today + 1
	return maxi(0, n - e.surcharge_from + 1) * e.surcharge_step


## Nights a night buy rests after use at this building level (the War Room's Battle plan and the
## Gatehouse's Open the gate rest less at higher levels), plus difficulty level 2's extra night.
static func wait_for(run: RunState, bd: BuyData) -> int:
	return bd.wait_at(run.building_level(_building_of(bd.id))) + run.night_buy_extra_wait()


## Every buy you can use today, in building order. Lines you can't buy right now still show, with
## can_buy false and why_not set. Only buildings you have built, and buys their level allows.
static func list(run: RunState) -> Array[DayBuy]:
	var out: Array[DayBuy] = []
	for b: BuildingData in Castle.all():
		for d: DayBuy in for_building(run, b.id):
			out.append(d)
	return out


static func for_building(run: RunState, building: StringName) -> Array[DayBuy]:
	var out: Array[DayBuy] = []
	var b: BuildingData = Castle.by_id(building)
	var lvl: int = run.building_level(building)
	if b == null or lvl <= 0:
		return out
	for bd: BuyData in b.buys:
		if bd.level_needed > lvl:
			continue
		var d: DayBuy = _line(run, b, bd, lvl)
		if d != null:
			out.append(d)
	return out


static func _line(run: RunState, b: BuildingData, bd: BuyData, lvl: int) -> DayBuy:
	var n: int = int(run.bought.get(bd.id, 0))
	var d := DayBuy.new(bd.id, bd.display_name, bd.text_at(lvl), 0, b.id, bd.kind)
	d.pick = bd.pick
	d.power = bd.power
	# Gone for this run: hide it.
	var most: int = lvl if bd.max_by_level else bd.max_buys
	if bd.id == &"upgrade_keep":
		if run.keep_tier >= 4:
			return null
		d.price = run.keep_price()
		d.effect_text = "Your shop sells %d-cost units from now on." % (run.keep_tier + 2)
	elif bd.id == &"buy_back":
		var bb: Dictionary = CastleGear.buyback(run)
		if bb.is_empty():
			return null
		var g: GearData = CastleGear.data(bb["id"])
		d.price = price(run, bd)
		d.effect_text = "A trader brings the %s the elite wore last night. You choose who gets it before your next fight." % g.display_name
	elif most > 0 and n >= most:
		return null
	else:
		d.price = price(run, bd)
	if bd.power:
		d.price += surcharge(run.power_today)
	var why: String = _why_not(run, bd)
	if why == "" and run.gold < d.price:
		d.need_gold = d.price - run.gold
		why = need_gold_text(d.need_gold)
	if why != "":
		d.can_buy = false
		d.why_not = why
	return d


## "You need 4 more gold." (the same words on every screen).
static func need_gold_text(n: int) -> String:
	return "You need %d more gold." % maxi(1, n)


## Price before the surcharge (for Hire and Train recruit: the cheapest pick).
static func price(run: RunState, bd: BuyData) -> int:
	var n: int = int(run.bought.get(bd.id, 0))
	match bd.id:
		&"repair":
			return run.repair_price()
		&"hire":
			var cheapest: int = 1
			var offer: Array[UnitData] = hire_offer(run)
			if not offer.is_empty():
				cheapest = 99
				for u: UnitData in offer:
					cheapest = mini(cheapest, u.cost)
			return cheapest + bd.price_after(n)
		&"train_recruit":
			return EconomyConfig.main().train_cost_x * _cheapest_1star(run) + bd.price_after(n)
	return bd.price_after(n)


static func _cheapest_1star(run: RunState) -> int:
	var c: int = 1
	var found: bool = false
	for o: OwnedUnit in run.all_units():
		if o.star == 1 and (not found or o.data.cost < c):
			c = o.data.cost
			found = true
	return c


static func _why_not(run: RunState, bd: BuyData) -> String:
	if bd.kind == &"night":
		if run.tonight.has(bd.id):
			return "Bought for tonight"
		if bd.camp and run.camp_ordered_tonight():
			return "One Camp order a night"
		var ready: int = int(run.ready_night.get(bd.id, 1))
		if bd.camp:
			ready = maxi(ready, run.camp_ready_night)
		if run.night < ready:
			var w: int = ready - run.night
			return "Ready in %d night%s" % [w, "" if w == 1 else "s"]
		if bd.not_last_night and run.night >= RunState.NIGHTS:
			return "Not on the last night"
	if bd.id == &"loan" and run.loan_due > 0:
		return "Pay back your last loan first"
	if bd.once_a_night and run.bought_today.has(bd.id):
		return "Once a night"
	match bd.id:
		&"repair":
			if run.castle_health >= run.castle_max:
				return "Your castle is at full health"
		&"hire":
			if run.bench.find(null) < 0:
				return "Your bench is full"
			if hire_offer(run).is_empty():
				return "No units left to hire"
		&"train_recruit":
			if options(run, bd.id).is_empty():
				return "No 1-star units"
		&"guard":
			if run.bench.find(null) < 0:
				return "Your bench is full"
			if guard_offer(run).is_empty():
				return "No guards left to pick"
		&"champion":
			if options(run, bd.id).is_empty():
				return "No heroine on your team"
		&"blessing":
			if run.boon_choices(1).is_empty():
				return "No boons left"
		&"dinner":
			if _heroines_owned(run).is_empty():
				return "No heroine on your team"
	return ""


## What you can pick for a buy with a pick: [{"value": Variant, "label": String, "sub": String, "price": int}].
static func options(run: RunState, id: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var bd: BuyData = _data(id)
	if bd == null:
		return out
	var n: int = int(run.bought.get(id, 0))
	var extra: int = surcharge(run.power_today) if bd.power else 0
	match bd.pick:
		&"hire":
			for u: UnitData in hire_offer(run):
				var owned: int = 0
				for o: OwnedUnit in run.all_units():
					if o.data == u:
						owned += o.copies()
				out.append({"value": u, "label": u.short_name, "sub": ("You own %d." % owned) if owned > 0 else "%d-cost" % u.cost,
						"price": u.cost + bd.price_after(n) + extra})
		&"guard":
			for u: UnitData in guard_offer(run):
				out.append({"value": u, "label": u.short_name, "sub": "%d-cost" % u.cost, "price": bd.price_after(n) + extra})
		&"unit_1star":
			for o: OwnedUnit in run.all_units():
				if o.star == 1:
					out.append({"value": o, "label": o.data.short_name, "sub": "%d-cost" % o.data.cost,
							"price": EconomyConfig.main().train_cost_x * o.data.cost + bd.price_after(n) + extra})
		&"heroine":
			var seen: Dictionary = {}
			for o: OwnedUnit in run.all_units():
				if o.data.is_heroine and not seen.has(o.data.id):
					seen[o.data.id] = true
					out.append({"value": o.data.id, "label": o.data.short_name, "sub": "", "price": bd.price_after(n) + extra})
		&"boon":
			# Chapel level 1: one random boon. Level 2: pick 1 of 2. Level 3: pick 1 of 3.
			var count: int = clampi(run.building_level(&"chapel"), 1, 3)
			for b: BoonData in run.boon_choices(count, 100 + run.night):
				out.append({"value": b.id, "label": b.display_name, "sub": b.text, "price": bd.price_after(n) + extra})
		&"trait":
			for t: TraitData in run.content.traits:
				# A Banner: one per trait (GDD section 15, "At most one added trait counts toward any one trait").
				if id == &"banner" and run.banners.has(t.id):
					continue
				out.append({"value": t.id, "label": t.display_name, "sub": "", "price": bd.price_after(n) + extra})
	return out


static func _data(id: StringName) -> BuyData:
	for b: BuildingData in Castle.all():
		var bd: BuyData = b.buy_by_id(id)
		if bd != null:
			return bd
	return null


static func _building_of(id: StringName) -> StringName:
	for b: BuildingData in Castle.all():
		if b.buy_by_id(id) != null:
			return b.id
	return &""


## Buys it. `pick` is one of options()'s values for buys with a pick.
static func buy(run: RunState, id: StringName, pick: Variant = null) -> bool:
	if not run.is_day():
		return false
	if id == &"upgrade_keep":
		return run.building_level(&"keep") > 0 and run.upgrade_keep()
	var line: DayBuy = null
	for b: DayBuy in list(run):
		if b.id == id:
			line = b
	if line == null:
		return false
	var bd: BuyData = _data(id)
	var cost: int = line.price
	var what: String = bd.display_name
	if bd.pick != &"":
		var found: bool = false
		for o: Dictionary in options(run, id):
			if o["value"] == pick:
				found = true
				cost = int(o["price"])
				what = "%s: %s" % [bd.display_name, o["label"]]
		if not found:
			return false
	if not line.can_buy and not (line.need_gold > 0 and run.gold >= cost):
		return false
	if run.gold < cost:
		return false
	run.spend(cost)
	run.bought[id] = int(run.bought.get(id, 0)) + 1
	if bd.power:
		run.power_today += 1
	if bd.once_a_night:
		run.bought_today[id] = true
	if bd.kind == &"night":
		run.tonight[id] = true
		var wait: int = wait_for(run, bd)
		run.ready_night[id] = run.night + wait + 1
		if bd.camp:
			run.camp_ready_night = run.night + wait + 1
	run.note_buy(what)
	_apply_now(run, id, pick)
	run.changed.emit()
	return true


static func _apply_now(run: RunState, id: StringName, pick: Variant) -> void:
	match id:
		&"interest":
			run.has_interest = true
		&"drill":
			run.drill_tonight = true
		&"repair":
			run.repairs_bought += 1
			run.castle_health = mini(run.castle_max, run.castle_health + EconomyConfig.main().repair_health)
		&"feast":
			# Kitchens level 3: the Feast also heals the castle.
			if run.building_level(&"kitchens") >= 3:
				run.castle_health = mini(run.castle_max, run.castle_health + EconomyConfig.main().feast_heal)
		&"loan":
			run.gold += EconomyConfig.main().loan_gold
			run.loan_due += EconomyConfig.main().loan_back
		&"dinner":
			_dinner(run)
		&"savings":
			run.savings += 1
		&"buy_back":
			CastleGear.buy_back(run)
		&"muster":
			run.pool.muster[pick] = int(run.pool.muster.get(pick, 0)) + 1
		&"banner":
			run.banners[pick] = int(run.banners.get(pick, 0)) + 1
		&"champion":
			run.champion = pick
		&"blessing":
			run.add_boon(pick)
		&"guard":
			var g: UnitData = pick
			run.pool.take(g)
			run.last_guard = OwnedUnit.new(g, 1, 0)
			run.bench[run.bench.find(null)] = run.last_guard
			run.combine_all()
		&"hire":
			var u: UnitData = pick
			run.pool.take(u)
			run.bench[run.bench.find(null)] = OwnedUnit.new(u, 1, u.cost)
			run.hire_offer.erase(u)
			run.combine_all()
		&"train_recruit":
			# A 2-star stands for 3 copies: the 2 more come out of the pool, and what it is worth when sold
			# (paid) grows by them, as with a combine. Copies the pool didn't have are marked short.
			var o: OwnedUnit = pick
			var taken: int = mini(2, run.pool.count(o.data))
			run.pool.take(o.data, taken)
			o.star = 2
			o.paid += taken * o.data.cost
			o.short += 2 - taken
			run.combine_all()


## Great Hall level 3, once a run: every heroine you own (bench and board, copies once) gets bond. Game
## pays it into the profile (RunState.bond_due).
static func _dinner(run: RunState) -> void:
	for id: StringName in _heroines_owned(run):
		run.add_bond_due(id, EconomyConfig.main().dinner_bond)


static func _heroines_owned(run: RunState) -> Array[StringName]:
	var out: Array[StringName] = []
	for o: OwnedUnit in run.all_units():
		if o.data.is_heroine and not out.has(o.data.id):
			out.append(o.data.id)
	return out


## Hire: 3 units (4 from castle level 3), one a copy of a unit you own. Same offer all day.
static func hire_offer(run: RunState) -> Array[UnitData]:
	if run.hire_offer_night == run.night:
		return run.hire_offer
	run.hire_offer_night = run.night
	run.hire_offer.clear()
	var rng: Pcg32 = RngStreams.make(run.run_seed, RngStreams.Stream.SHOP, run.night, 0, 900)
	var count: int = 4 if run.castle_level >= 3 else 3
	var owned: Array[UnitData] = []
	for o: OwnedUnit in run.all_units():
		if not owned.has(o.data) and run.pool.count(o.data) > 0:
			owned.append(o.data)
	if not owned.is_empty():
		run.hire_offer.append(owned[rng.bounded(owned.size())])
	var row: Array = ShopPool.odds(run.keep_tier)
	var tries: int = 0
	while run.hire_offer.size() < count and tries < 40:
		tries += 1
		var c: Array[UnitData] = []
		for cost: int in range(1, 6):
			if int(row[cost - 1]) <= 0:
				continue
			for u: UnitData in run.content.units_of_cost(cost):
				if run.pool.count(u) > 0 and not run.hire_offer.has(u):
					c.append(u)
		if c.is_empty():
			break
		run.hire_offer.append(c[rng.bounded(c.size())])
	return run.hire_offer


## Barracks level 3: 3 different free guards to pick from, copies of 1-, 2- or 3-cost units you own that
## the pool still has (1-costs when you own none). Same offer all day.
static func guard_offer(run: RunState) -> Array[UnitData]:
	if run.guard_offer_night == run.night:
		return run.guard_offer
	run.guard_offer_night = run.night
	run.guard_offer.clear()
	var can: Array[UnitData] = []
	for o: OwnedUnit in run.all_units():
		if o.data.cost <= 3 and run.pool.count(o.data) > 0 and not can.has(o.data):
			can.append(o.data)
	if can.is_empty():
		for u: UnitData in run.content.units_of_cost(1):
			if run.pool.count(u) > 0:
				can.append(u)
	var rng: Pcg32 = RngStreams.make(run.run_seed, RngStreams.Stream.SHOP, run.night, 0, 998)
	while run.guard_offer.size() < GUARD_CHOICES and not can.is_empty():
		run.guard_offer.append(can.pop_at(rng.bounded(can.size())))
	return run.guard_offer


# ---------------------------------------------------------------- at night

## Shop odds tonight, or [] for the normal ones (Open the gate moves odds to the 4- and 5-costs).
static func shop_odds(run: RunState) -> Array:
	if not run.tonight.has(&"open_gate"):
		return []
	var row: Array = ShopPool.odds(run.keep_tier).duplicate()
	var moved: int = 0
	var gate: Array[int] = EconomyConfig.main().open_gate_odds
	for i: int in [3, 4]:
		if int(row[i]) > 0:
			row[i] = int(row[i]) + gate[i]
			moved += gate[i]
	row[0] = maxi(0, int(row[0]) - moved)
	return row


## Tonight's buys on one fight: Drill, Feast, Shield wall, Holy water, Boiling oil, Banner, Champion.
static func apply_to_fight(run: RunState, s: FightSetup) -> void:
	var front: int = 99
	for p: UnitPlacement in s.player:
		front = mini(front, Hex.cell(p.hex).y)
	for p: UnitPlacement in s.player:
		if run.drill_tonight:
			p.add_bonus(Stat.Kind.ATTACK, _value(run, &"drill", &"training_field"))
			# Training Field level 3: Drill also starts every unit with mana.
			if run.building_level(&"training_field") >= 3:
				p.start_mana += EconomyConfig.main().drill_mana
		if run.tonight.has(&"feast"):
			p.add_bonus(Stat.Kind.HEALTH, _value(run, &"feast", &"kitchens"))
		if run.tonight.has(&"shield_wall") and Hex.cell(p.hex).y == front:
			p.armor_flat += _value(run, &"shield_wall", &"armory")
		if run.tonight.has(&"holy_water"):
			p.shield_pm += _value(run, &"holy_water", &"chapel")
		if run.champion != &"" and p.data.id == run.champion:
			var c: int = _value(run, &"champion", &"great_hall")
			p.add_bonus(Stat.Kind.HEALTH, c)
			p.add_bonus(Stat.Kind.ATTACK, c)
	# War Room level 3: the extra unit from Battle plan (the one past tonight's team size, farthest back in
	# board order) starts each fight with full mana.
	if battle_plan_units(run) > 0 and run.building_level(&"war_room") >= 3:
		for i: int in range(run.team_size_for(run.night), s.player.size()):
			s.player[i].start_mana += BATTLE_PLAN_MANA
	if run.tonight.has(&"boiling_oil"):
		s.enemy_health_pm -= _value(run, &"boiling_oil", &"walls")
	for t: StringName in run.banners:
		s.trait_bonus[t] = int(s.trait_bonus.get(t, 0)) + int(run.banners[t])


static func _value(run: RunState, id: StringName, building: StringName) -> int:
	var bd: BuyData = _data(id)
	return bd.value_at(run.building_level(building)) if bd != null else 0


## Archer's shot: one random enemy (never the boss) out of tonight's first wave, at every Watchtower level.
static func archers_shot_waves(_run: RunState) -> int:
	return 1


static func archers_shot(run: RunState, wave: Array[UnitPlacement], fight: int = 1) -> void:
	var can: Array[int] = []
	for i: int in wave.size():
		if run.boss_for(run.night) == null or wave[i].data != run.boss_for(run.night):
			can.append(i)
	if wave.size() <= 1 or can.is_empty():
		return
	var rng: Pcg32 = RngStreams.make(run.run_seed, RngStreams.Stream.WAVES, run.night, fight, 77)
	wave.remove_at(can[rng.bounded(can.size())])


## Free rerolls from the Gatehouse's Trader (its value at this Gatehouse level).
static func trader_rerolls(run: RunState) -> int:
	return _value(run, &"trader", &"gatehouse")


## Extra units on your board tonight from the War Room's Battle plan (0 without it).
static func battle_plan_units(run: RunState) -> int:
	if not run.tonight.has(&"battle_plan"):
		return 0
	return maxi(1, _value(run, &"battle_plan", &"war_room"))


## How many nights ahead the Watchtower shows (0 without it).
static func scout_nights(run: RunState) -> int:
	match run.building_level(&"watchtower"):
		1:
			return 2
		2:
			return 4
		3:
			return RunState.NIGHTS
	return 0
