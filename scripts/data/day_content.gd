## Everything the day needs, in one file (data/day_content.tres).
class_name DayContent
extends Resource

@export var config: DayConfig
@export var features: RunFeatures
@export var buildings: Array[BuildingData] = []
@export var events: Array[DayEventData] = []
@export var relics: Array[RelicData] = []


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
