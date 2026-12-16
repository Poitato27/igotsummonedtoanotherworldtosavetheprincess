## Everything the day needs, in one file (data/day_content.tres).
class_name DayContent
extends Resource

@export var config: DayConfig
@export var features: RunFeatures
@export var buildings: Array[BuildingData] = []
@export var events: Array[DayEventData] = []
@export var relics: Array[RelicData] = []
## Partner perks, 2 per built romance option (M3: the Knight-Commander's; M6 adds the rest).
@export var perks: Array[PartnerPerkData] = []


func building(id: StringName) -> BuildingData:
	for b: BuildingData in buildings:
		if b.id == id:
			return b
	return null


func event(id: StringName) -> DayEventData:
	for e: DayEventData in events:
		if e.id == id:
			return e
	return null


func relic(id: StringName) -> RelicData:
	id = RelicData.base_id(id)
	for r: RelicData in relics:
		if r.id == id:
			return r
	return null


func perk(id: StringName) -> PartnerPerkData:
	for p: PartnerPerkData in perks:
		if p.id == id:
			return p
	return null


## The perks of one romance option, Heart 2's first.
func perks_of(unit: StringName) -> Array[PartnerPerkData]:
	var out: Array[PartnerPerkData] = []
	for p: PartnerPerkData in perks:
		if p.unit == unit:
			out.append(p)
	out.sort_custom(func(a: PartnerPerkData, b: PartnerPerkData) -> bool: return a.heart < b.heart)
	return out
