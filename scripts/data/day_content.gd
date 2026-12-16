## Everything the day needs, in one file (data/day_content.tres).
class_name DayContent
extends Resource

@export var config: DayConfig
@export var features: RunFeatures
@export var buildings: Array[BuildingData] = []
@export var events: Array[DayEventData] = []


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
