## The castle between runs (GDD section 6): building levels and castle levels, bought with Renown.
## Works on a Profile; every change saves it.
class_name Castle
extends RefCounted

## Order on the grounds and in lists.
const IDS: Array[StringName] = [&"keep", &"barracks", &"bank", &"training_field", &"walls", &"great_hall",
		&"kitchens", &"armory", &"watchtower", &"chapel", &"war_room", &"gatehouse"]
const MAX_LEVEL: int = 4
## Renown to reach castle level 2, 3, 4.
const LEVEL_PRICES: Array[int] = [60, 150, 250]
## Reach this night once, or play this many runs, to buy castle level 2 / 3. Level 4 needs a run won on
## Normal or harder (a Story win doesn't count).
const LEVEL_NIGHT: Array[int] = [4, 7]
const LEVEL_RUNS: Array[int] = [4, 8]
## What each castle level opens (index 0 = level 1).
const LEVEL_TEXTS: Array[String] = [
	"Keep, Barracks, Bank and Training Field. Walls and Great Hall can be built.",
	"Kitchens, Armory, Watchtower and Chapel can be built, and your bench gets a 10th slot.",
	"War Room and Gatehouse can be built. Hire shows 4 units.",
	"Harder difficulty levels open.",
]

static var _all: Array[BuildingData] = []


static func all() -> Array[BuildingData]:
	if _all.is_empty():
		for id: StringName in IDS:
			_all.append(load("res://data/buildings/%s.tres" % id) as BuildingData)
	return _all


static func by_id(id: StringName) -> BuildingData:
	for b: BuildingData in all():
		if b.id == id:
			return b
	return null


## A building's level for this profile (free buildings are always at least level 1).
static func level(p: Profile, id: StringName) -> int:
	var b: BuildingData = by_id(id)
	var l: int = p.building_level(id) if p != null else 0
	if b != null and b.free and (p == null or p.castle_built):   # r3tut: before the build tutorial only what you built stands
		l = maxi(l, 1)
	return l


## Every building's level, for RunState.use_castle().
static func levels(p: Profile) -> Dictionary:
	var out: Dictionary = {}
	for b: BuildingData in all():
		out[b.id] = level(p, b.id)
	return out


## Renown for the next level (build = level 1), or -1 when it's at its top level.
static func next_cost(p: Profile, id: StringName) -> int:
	var b: BuildingData = by_id(id)
	var l: int = level(p, id)
	if b == null or l >= b.max_level():
		return -1
	return b.costs[l]


## Why you can't build or upgrade it now, or "" if you can.
static func why_not(p: Profile, id: StringName) -> String:
	var b: BuildingData = by_id(id)
	var cost: int = next_cost(p, id)
	if b == null or cost < 0:
		return "Top level"
	if not p.castle_built and Tutorial.build_why_not(p, id) != "":   # r3tut: the build tutorial goes in order
		return Tutorial.build_why_not(p, id)   # r3tut
	if p.castle_level < b.castle_level_needed:
		return "Needs castle level %d" % b.castle_level_needed
	if p.renown < cost:
		return "You need %d more Renown" % (cost - p.renown)
	return ""


## Builds it (level 0 -> 1) or upgrades it, paying Renown. Saves the profile.
static func raise(p: Profile, id: StringName) -> bool:
	if why_not(p, id) != "":
		return false
	p.renown -= next_cost(p, id)
	p.buildings[id] = level(p, id) + 1
	p.save()
	return true


## Renown for the next castle level, or -1 at the top.
static func castle_price(p: Profile) -> int:
	if p.castle_level >= MAX_LEVEL:
		return -1
	return LEVEL_PRICES[p.castle_level - 1]


## What the next castle level needs besides Renown, in plain words ("" for nothing).
static func castle_needs(p: Profile) -> String:
	match p.castle_level:
		1, 2:
			var i: int = p.castle_level - 1
			return "Reach night %d once, or play %d runs." % [LEVEL_NIGHT[i], LEVEL_RUNS[i]]
		3:
			return "Win a run on Normal or harder."
	return ""


## The highest night any run reached (Profile.best_night).
static func best_night(p: Profile) -> int:
	return p.best_night


static func castle_why_not(p: Profile) -> String:
	var price: int = castle_price(p)
	if price < 0:
		return "Top level"
	var met: bool = true
	match p.castle_level:
		1, 2:
			var i: int = p.castle_level - 1
			met = best_night(p) >= LEVEL_NIGHT[i] or p.runs_played >= LEVEL_RUNS[i]
		3:
			met = p.normal_wins >= 1
	if not met:
		return castle_needs(p)
	if p.renown < price:
		return "You need %d more Renown" % (price - p.renown)
	return ""


static func raise_castle(p: Profile) -> bool:
	if castle_why_not(p) != "":
		return false
	p.renown -= castle_price(p)
	p.castle_level += 1
	p.save()
	return true
