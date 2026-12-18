## The building buys of the day (GDD section 6): which ones you can use, their prices, waits and the
## power-buy surcharge, buying them, and what they do to tonight's fights and shops.
## The state lives in RunState (buildings, bought, ready_night, tonight ...); this holds the rules.
class_name CastleBuys
extends RefCounted

## Power buys: the 3rd one in a day costs 5 more, the 4th 10 more, the 5th 15 more (and so on).
const SURCHARGE_FROM: int = 3
const SURCHARGE_STEP: int = 5
const LOAN_GOLD: int = 15
const LOAN_BACK: int = 20
const SAVINGS_GOLD: int = 2
const HIRE_EXTRA: int = 4
const TRAIN_BASE: int = 6
const OPEN_GATE_ODDS: Array[int] = [-6, 0, 0, 4, 2]


static func surcharge(power_bought_today: int) -> int:
	var n: int = power_bought_today + 1
	return maxi(0, n - SURCHARGE_FROM + 1) * SURCHARGE_STEP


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
	elif most > 0 and n >= most:
		return null
	else:
		d.price = price(run, bd)
	if bd.power:
		d.price += surcharge(run.power_today)
	var why: String = _why_not(run, bd)
	if why == "" and run.gold < d.price:
		why = "Not enough gold"
	if why != "":
		d.can_buy = false
		d.why_not = why
	return d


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
			return 4 * _cheapest_1star(run) + bd.price_after(n)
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
	if bd.once_a_night and run.bought_today.has(bd.id):
		return "Once a night"
	match bd.id:
		&"repair":
			if run.castle_health >= run.castle_max:
				return "The walls are fine"
		&"hire":
			if run.bench.find(null) < 0:
				return "Your bench is full"
			if hire_offer(run).is_empty():
				return "No units left to hire"
		&"train_recruit":
			if options(run, bd.id).is_empty():
				return "No 1-star units"
		&"champion":
			if options(run, bd.id).is_empty():
				return "No heroine in your army"
		&"blessing":
			if run.boon_choices(1).is_empty():
				return "No boons left"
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
		&"unit_1star":
			for o: OwnedUnit in run.all_units():
				if o.star == 1:
					out.append({"value": o, "label": o.data.short_name, "sub": "%d-cost" % o.data.cost,
							"price": 4 * o.data.cost + bd.price_after(n) + extra})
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
				out.append({"value": t.id, "label": t.display_name, "sub": "", "price": bd.price_after(n) + extra})
	return out


static func _data(id: StringName) -> BuyData:
	for b: BuildingData in Castle.all():
		var bd: BuyData = b.buy_by_id(id)
		if bd != null:
			return bd
	return null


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
	if bd.pick != &"":
		var found: bool = false
		for o: Dictionary in options(run, id):
			if o["value"] == pick:
				found = true
				cost = int(o["price"])
		if not found:
			return false
	if not line.can_buy and not (line.why_not == "Not enough gold" and run.gold >= cost):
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
		var wait: int = bd.wait + run.night_buy_extra_wait()
		run.ready_night[id] = run.night + wait + 1
		if bd.camp:
			run.camp_ready_night = run.night + wait + 1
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
			run.castle_health = mini(run.castle_max, run.castle_health + RunState.REPAIR_HEALTH)
		&"loan":
			run.gold += LOAN_GOLD
			run.loan_due += LOAN_BACK
		&"savings":
			run.savings += 1
		&"muster":
			run.pool.muster[pick] = int(run.pool.muster.get(pick, 0)) + 1
		&"banner":
			run.banners[pick] = int(run.banners.get(pick, 0)) + 1
		&"champion":
			run.champion = pick
		&"blessing":
			run.add_boon(pick)
		&"hire":
			var u: UnitData = pick
			run.pool.take(u)
			run.bench[run.bench.find(null)] = OwnedUnit.new(u, 1, u.cost)
			run.hire_offer.erase(u)
			run.combine_all()
		&"train_recruit":
			var o: OwnedUnit = pick
			var left: int = run.pool.count(o.data)
			run.pool.take(o.data, mini(2, left))
			o.star = 2
			run.combine_all()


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


# ---------------------------------------------------------------- at night

## Shop odds tonight, or [] for the normal ones (Open the gate moves odds to the 4- and 5-costs).
static func shop_odds(run: RunState) -> Array:
	if not run.tonight.has(&"open_gate"):
		return []
	var row: Array = ShopPool.odds(run.keep_tier).duplicate()
	var moved: int = 0
	for i: int in [3, 4]:
		if int(row[i]) > 0:
			row[i] = int(row[i]) + OPEN_GATE_ODDS[i]
			moved += OPEN_GATE_ODDS[i]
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
	if run.tonight.has(&"boiling_oil"):
		s.enemy_health_pm -= _value(run, &"boiling_oil", &"walls")
	for t: StringName in run.banners:
		s.trait_bonus[t] = int(s.trait_bonus.get(t, 0)) + int(run.banners[t])


static func _value(run: RunState, id: StringName, building: StringName) -> int:
	var bd: BuyData = _data(id)
	return bd.value_at(run.building_level(building)) if bd != null else 0


## Archer's shot: one random enemy (never the boss) out of tonight's first wave.
static func archers_shot(run: RunState, wave: Array[UnitPlacement]) -> void:
	var can: Array[int] = []
	for i: int in wave.size():
		if run.boss_for(run.night) == null or wave[i].data != run.boss_for(run.night):
			can.append(i)
	if wave.size() <= 1 or can.is_empty():
		return
	var rng: Pcg32 = RngStreams.make(run.run_seed, RngStreams.Stream.WAVES, run.night, 1, 77)
	wave.remove_at(can[rng.bounded(can.size())])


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
