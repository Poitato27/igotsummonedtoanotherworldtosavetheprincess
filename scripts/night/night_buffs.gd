## Tonight's bonuses from things that are not units (Night Effect, Midnight Bonus; relics and perks
## later), with the one stacking rule (GDD §4 "buff limit"):
## - a trait gets max +1 trait count per night; the first one you got works;
## - limited % bonuses on one stat add up to max +30% per unit; the extra is cut;
## - nerfs are added after the cut.
class_name NightBuffs
extends RefCounted

## Who a % bonus is for.
enum Who { ALL, TRAIT, UNIT }

var cfg: EconomyConfig
## trait id -> +count (already within the limit), and where it came from.
var trait_count: Dictionary[StringName, int] = {}
var trait_count_source: Dictionary[StringName, String] = {}
## +count that only works while the partner is on the board (Heart 3 Midnight Bonus).
var partner_only_trait: StringName = &""
## Parallel arrays of % entries.
var _who: PackedInt32Array = PackedInt32Array()
var _key: Array[StringName] = []   # trait id, or str(uid) for UNIT
var _stat: PackedInt32Array = PackedInt32Array()
var _pm: PackedInt32Array = PackedInt32Array()
var _limited: PackedByteArray = PackedByteArray()
var _source: PackedStringArray = PackedStringArray()


func _init(p_cfg: EconomyConfig) -> void:
	cfg = p_cfg


func has_trait_bonus(tid: StringName) -> bool:
	return trait_count.get(tid, 0) >= cfg.max_bonus_trait_count


## +1 trait count. Returns false ("Already +1 tonight") if the trait already has it.
func add_trait_count(tid: StringName, source: String, partner_only: bool = false) -> bool:
	if has_trait_bonus(tid):
		return false
	trait_count[tid] = trait_count.get(tid, 0) + 1
	trait_count_source[tid] = source
	if partner_only:
		partner_only_trait = tid
	return true


func add_stat(who: Who, key: StringName, stat: Stat.Kind, pm: int, limited: bool, source: String) -> void:
	_who.append(who)
	_key.append(key)
	_stat.append(stat)
	_pm.append(pm)
	_limited.append(1 if limited else 0)
	_source.append(source)


## The bonus array for one unit (indexed by Stat.Kind): limited bonuses cut at +30% per stat, then nerfs.
func unit_bonus(data: UnitData, uid: int) -> PackedInt32Array:
	var limited := PackedInt32Array()
	limited.resize(Stat.Kind.size())
	var unlimited := PackedInt32Array()
	unlimited.resize(Stat.Kind.size())
	var any: bool = false
	for i: int in _who.size():
		if not _applies(i, data, uid):
			continue
		any = true
		if _limited[i] == 1 and _pm[i] > 0:
			limited[_stat[i]] += _pm[i]
		else:
			unlimited[_stat[i]] += _pm[i]
	if not any:
		return PackedInt32Array()
	var out := PackedInt32Array()
	out.resize(Stat.Kind.size())
	for s: int in out.size():
		out[s] = mini(limited[s], cfg.max_stat_bonus_pm) + unlimited[s]
	return out


## Limited % on this stat for this unit, before the cut (to see if a new bonus would only show "Max +30%").
func limited_total(data: UnitData, uid: int, stat: Stat.Kind) -> int:
	var total: int = 0
	for i: int in _who.size():
		if _stat[i] == stat and _limited[i] == 1 and _pm[i] > 0 and _applies(i, data, uid):
			total += _pm[i]
	return total


func _applies(i: int, data: UnitData, uid: int) -> bool:
	match _who[i]:
		Who.ALL:
			return true
		Who.TRAIT:
			return data.has_trait(_key[i])
		Who.UNIT:
			return _key[i] == StringName(str(uid))
	return false


## Trait-count gifts for the fight. The Heart 3 one only counts while the partner is on the board.
func fight_trait_bonus(partner_on_board: bool) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for tid: StringName in trait_count:
		if tid == partner_only_trait and not partner_on_board:
			continue
		out[tid] = trait_count[tid]
	return out
