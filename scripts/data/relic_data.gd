## A relic (GDD §4): a rule for the rest of the run, picked at the end of nights 1-3.
## Words come from writing/relics.csv by `id`. M3 has the 4 simplest (run 1); M4 adds the rest.
class_name RelicData
extends Resource

enum Kind { STAT_ALL, START_MANA, LESS_CASTLE_DAMAGE, OLD_COMRADES, WAR_DRUMS, HIRING_SERGEANT, TRAIT_DISCOUNT, RANK_AND_FILE, CREST, FIELD_MEDIC, IRON_WALL }

## War Drums and Crest are picked in two steps: the relic, then a trait ("war_drums:<trait id>" in the choices).
const TRAIT_SEP: String = ":"

@export var id: StringName = &""
@export var display_name: String = ""
@export var kind: Kind = Kind.STAT_ALL
## STAT_ALL: which stat, value per mille (100 = +10%). START_MANA: mana. LESS_CASTLE_DAMAGE: points less.
## WAR_DRUMS: per mille for the picked trait's main stat. TRAIT_DISCOUNT: gold less for units of `trait_id`.
## OLD_COMRADES: the free unit's cost (2). HIRING_SERGEANT: +1 Hire max cost.
## STAT_ALL + top_value: the highest-cost unit gets top_value more (Battle Standard).
## RANK_AND_FILE: value per different 1-cost unit on your field, max max_value. CREST: +1 count to the picked trait.
## FIELD_MEDIC: a Cleric's first heal of a fight × value. IRON_WALL: front row takes value per mille less.
@export var stat: Stat.Kind = Stat.Kind.NONE
@export var value: int = 0
## TRAIT_DISCOUNT: the trait (Fletchers' Guild: archer).
@export var trait_id: StringName = &""
## Battle Standard: extra per mille for your highest-cost unit (GDD §4).
@export var top_value: int = 0
## Rank and File: the most it can give.
@export var max_value: int = 0
## A *buy* relic: changes what you buy (GDD §4). From run 2 every offer has one if one can show.
@export var buy: bool = false
## One of the 4 simplest: the only relics on run 1 (pick 1 of 2).
@export var run_1: bool = true
@export var icon: String = "star"
@export var enabled: bool = true


func card_text() -> String:
	var w: Dictionary = WritingTable.find("relics.csv", "id", String(id))
	return str(w.get("card_text", display_name))


## The relic id of a choice ("war_drums:knight" -> war_drums).
static func base_id(choice: StringName) -> StringName:
	var s: String = String(choice)
	var i: int = s.find(TRAIT_SEP)
	return StringName(s.substr(0, i)) if i >= 0 else choice


## The trait of a choice ("war_drums:knight" -> knight), or empty.
static func choice_trait(choice: StringName) -> StringName:
	var s: String = String(choice)
	var i: int = s.find(TRAIT_SEP)
	return StringName(s.substr(i + 1)) if i >= 0 else &""


## The words on a relic pick button: "War Drums: Knight" for the trait step.
## Picked in two steps (relic, then a trait).
func picks_trait() -> bool:
	return kind == Kind.WAR_DRUMS or kind == Kind.CREST


static func choice_label(rel: RelicData, choice: StringName, cs: ContentSet) -> String:
	var tid: StringName = choice_trait(choice)
	if tid != &"":
		var t: TraitData = cs.trait_by_id(tid) if cs != null else null
		if rel.kind == Kind.CREST:
			return "%s: %s gets +1 every night" % [rel.display_name, t.display_name if t != null else String(tid)]
		return "%s: %s gets +15%% %s for the rest of the run" % [rel.display_name, t.display_name if t != null else String(tid), Stat.name_of(t.main_stat) if t != null else "main stat"]
	return "%s: %s" % [rel.display_name, rel.card_text()]
