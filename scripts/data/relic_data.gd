## A relic (GDD §4): a rule for the rest of the run, picked at the end of nights 1-3.
## Words come from writing/relics.csv by `id`. M3 has the 4 simplest (run 1); M4 adds the rest.
class_name RelicData
extends Resource

enum Kind { STAT_ALL, START_MANA, LESS_CASTLE_DAMAGE }

@export var id: StringName = &""
@export var display_name: String = ""
@export var kind: Kind = Kind.STAT_ALL
## STAT_ALL: which stat, value per mille (100 = +10%). START_MANA: mana. LESS_CASTLE_DAMAGE: points less.
@export var stat: Stat.Kind = Stat.Kind.NONE
@export var value: int = 0
## One of the 4 simplest: the only relics on run 1 (pick 1 of 2).
@export var run_1: bool = true
@export var icon: String = "star"
@export var enabled: bool = true


func card_text() -> String:
	var w: Dictionary = WritingTable.find("relics.csv", "id", String(id))
	return str(w.get("card_text", display_name))
