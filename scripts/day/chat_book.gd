## Bond chats (GDD §7): which chats are open, which wait for a dawn, and their words (writing/chats.csv).
## A normal unit's step chat plays right away when the step fills in the day; everything else waits for the
## next dawn, in the dawn order:
##   1. your partner's oldest waiting heart (chat + scene), then stop;
##   2. else another romance option's oldest waiting heart (lowest romance number), then stop;
##   3. else up to 2 step chats.
## Not played yet = waiting (the Gallery marks it "new").
class_name ChatBook
extends RefCounted

const FILE: String = "chats.csv"
const MAX_STEP_CHATS_AT_DAWN: int = 2


static func key(u: UnitData, cfg: DayConfig, stage: int) -> String:
	return "chat_%s_%s%d" % [u.id, "heart" if BondRules.uses_hearts(cfg, u) else "step", stage]


## The chat's row ({} if it isn't written).
static func row(chat_key: String) -> Dictionary:
	return WritingTable.find(FILE, "key", chat_key)


## Every open chat that hasn't played yet, for one unit, oldest first.
static func waiting_for(run: RunState, seen: PackedStringArray, u: UnitData) -> PackedStringArray:
	var out := PackedStringArray()
	for st: int in range(1, run.open_stage(u) + 1):
		var k: String = key(u, run.dcfg, st)
		if not seen.has(k) and not row(k).is_empty():
			out.append(k)
	return out


## What plays at this dawn, in order (GDD §7 dawn order).
static func dawn_queue(run: RunState, seen: PackedStringArray) -> PackedStringArray:
	var partner: UnitData = run.content.unit_by_id(run.partner)
	if partner != null and BondRules.uses_hearts(run.dcfg, partner):
		var mine: PackedStringArray = waiting_for(run, seen, partner)
		if not mine.is_empty():
			return PackedStringArray([mine[0]])
	var romance: Array[UnitData] = run.content.romance_options()
	for u: UnitData in romance:
		if u == partner or not BondRules.uses_hearts(run.dcfg, u):
			continue
		var w: PackedStringArray = waiting_for(run, seen, u)
		if not w.is_empty():
			return PackedStringArray([w[0]])
	var out := PackedStringArray()
	var units: Array[UnitData] = run.content.units.duplicate()
	units.sort_custom(func(a: UnitData, b: UnitData) -> bool: return String(a.id) < String(b.id))
	for u: UnitData in units:
		if BondRules.uses_hearts(run.dcfg, u):
			continue
		for k: String in waiting_for(run, seen, u):
			if out.size() < MAX_STEP_CHATS_AT_DAWN:
				out.append(k)
	return out


## The chat as the screen shows it: name, stage note, text, the 2 replies and answers, and the scene line.
## The adult placeholder is never shown in the base game (it is for the content pack, M8).
static func view(chat_key: String, content: ContentSet) -> Dictionary:
	var r: Dictionary = row(chat_key)
	if r.is_empty():
		return {}
	var u: UnitData = content.unit_by_id(StringName(str(r.get("unit", ""))))
	var text: String = str(r.get("text", ""))
	var note: String = ""
	if text.begins_with("["):
		var close: int = text.find("]")
		if close > 0:
			note = text.substr(1, close - 1)
			text = text.substr(close + 1).strip_edges()
	var stage: String = str(r.get("stage", ""))
	var title: String = ("Heart %s" % stage.trim_prefix("heart")) if stage.begins_with("heart") else ("Step %s" % stage.trim_prefix("step"))
	return {
		"key": chat_key, "unit": u, "name": u.display_name if u != null else "", "title": title,
		"note": note, "text": text,
		"replies": [str(r.get("reply_a", "")), str(r.get("reply_b", ""))],
		"answers": [str(r.get("answer_a", "")), str(r.get("answer_b", ""))],
		"scene": str(r.get("scene_sfw", "")),
	}


## What it takes to open a stage, for locked Gallery entries.
static func requirement(u: UnitData, cfg: DayConfig, stage: int) -> String:
	if BondRules.uses_hearts(cfg, u):
		var need: String = "Reach %d bond with %s" % [stage * cfg.romance_heart, u.first_name()]
		if stage == 3 and u.heart3_trait != null:
			need += ", and win a fight with her and 3 other %s units on the board" % u.heart3_trait.display_name
		return need
	return "Reach %d bond with %s" % [stage * cfg.normal_step, u.first_name()]


## Stages a unit has: 5 hearts, or 2 steps.
static func stage_count(u: UnitData, cfg: DayConfig) -> int:
	return cfg.romance_bar / cfg.romance_heart if BondRules.uses_hearts(cfg, u) else cfg.normal_bar / cfg.normal_step
