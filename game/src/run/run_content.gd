## Everything a run needs on top of ContentSet (data/run/run_content.tres): enemy types, enemy bodies,
## bosses and night modifiers. Exported builds can't scan folders, so new content is added here.
class_name RunContent
extends Resource

@export var enemy_types: Array[EnemyTypeData] = []
## Shared enemy bodies, index = cost - 1.
@export var melee_bodies: Array[UnitData] = []
@export var ranged_bodies: Array[UnitData] = []
@export var brannoc: UnitData
@export var vex: UnitData
@export var malgrave: UnitData
## The army each boss brings (no rule of its own).
@export var brannoc_army: EnemyTypeData
@export var vex_army: EnemyTypeData
@export var malgrave_army: EnemyTypeData
@export var modifiers: Array[NightModifierData] = []
## Heroine nights (GDD section 15), one for each heroine: the run's advisor brings hers.
@export var heroine_nights: Array[NightModifierData] = []
## Night 0 (GDD section 4, "Night 0: the first night"): wild animals instead of Malgrave's army.
@export var wild_animals: EnemyTypeData
@export var wolf: UnitData
@export var boar: UnitData
@export var bear: UnitData

const PATH: String = "res://data/run/run_content.tres"

static var _default: RunContent

## Each enemy type's painted sets in art/units/: type id -> [melee body art, ranged body art]. A type
## not listed (the boss armies) or a set not painted yet draws as the raider (UnitArt.art_id).
const BODY_ART: Dictionary = {
	&"raiders": [&"raider", &"raider_archer"],
	&"ambushers": [&"ambusher", &"ambusher_archer"],
	&"brutes": [&"brute", &"brute_thrower"],
	&"casters": [&"caster_staff", &"caster"],
}

## Bodies renamed for one enemy type, cached: key "type:m|r:cost:elite".
var _named: Dictionary = {}


static func default() -> RunContent:
	if _default == null:
		_default = load(PATH)
	return _default


func modifier(id: StringName) -> NightModifierData:
	for m: NightModifierData in modifiers:
		if m.id == id:
			return m
	return null


## The heroine night this heroine brings, or null.
func heroine_night(heroine: StringName) -> NightModifierData:
	for m: NightModifierData in heroine_nights:
		if m.heroine == heroine:
			return m
	return null


func enemy_type(id: StringName) -> EnemyTypeData:
	for t: EnemyTypeData in enemy_types:
		if t.id == id:
			return t
	return null


## The body for one enemy, with tonight's type name and elite threat.
func body(et: EnemyTypeData, ranged: bool, cost: int, elite: bool = false) -> UnitData:
	var key: String = "%s:%s:%d:%s" % [et.id if et != null else &"", "r" if ranged else "m", cost, "e" if elite else ""]
	if _named.has(key):
		return _named[key]
	var base: UnitData = (ranged_bodies if ranged else melee_bodies)[clampi(cost, 1, 5) - 1]
	var u: UnitData = base.duplicate(false)
	var names: PackedStringArray = PackedStringArray()
	if et != null:
		names = et.ranged_names if ranged else et.melee_names
	if names.size() >= cost:
		u.short_name = names[cost - 1]
		u.full_name = names[cost - 1]
	u.art_id = body_art(et, ranged)
	if elite:
		u.threat = 2
	_named[key] = u
	return u


## The painted set one enemy type's melee or ranged bodies use (&"" for types without their own).
static func body_art(et: EnemyTypeData, ranged: bool) -> StringName:
	if et == null or not BODY_ART.has(et.id):
		return &""
	var pair: Array = BODY_ART[et.id]
	return pair[1 if ranged else 0]


## An elite copy of one body (threat 2, the "!" mark), cached.
func elite_of(u: UnitData) -> UnitData:
	var key: String = "elite:%s" % u.id
	if _named.has(key):
		return _named[key]
	var e: UnitData = u.duplicate(false)
	e.threat = 2
	_named[key] = e
	return e
