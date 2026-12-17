## Her short lines (GDD §7 "Lines"). Text lines (writing/partner_lines.csv): end-of-night, Hang Out and
## "we lost a fight", in 3 sets by heart level (hearts 0-1 = a, 2-3 = b, 4-5 = c); a line doesn't repeat
## until every line of that kind in her set has played. Voiced lines (writing/voiced_lines.csv): reacting
## dawn, run end and heart reached. Normal units' Hang Out lines come from a pool by first class.
class_name PartnerLines
extends RefCounted

const TEXT: String = "partner_lines.csv"
const VOICED: String = "voiced_lines.csv"
## The first night end of a run: the hook line takes the place of her end-of-night line (§9a beat order).
const HOOK: String = "Your army is gone at dawn. She stays."


static func line_set(hearts: int) -> String:
	return "a" if hearts <= 1 else ("b" if hearts <= 3 else "c")


## Her text line of this kind (night_end, hang_out, fight_lost) for her heart level, not played before
## while others of that kind in her set wait. Marks it played in `played`. {} if none is written.
static func pick(unit: StringName, kind: String, hearts: int, played: PackedStringArray) -> Dictionary:
	var set: String = "" if kind == "fight_lost" else line_set(hearts)
	var group: Array[Dictionary] = []
	for r: Dictionary in WritingTable.rows(TEXT):
		if str(r.get("unit", "")) == String(unit) and str(r.get("kind", "")) == kind and str(r.get("set", "")) == set:
			group.append(r)
	if group.is_empty():
		return {}
	var fresh: Array[Dictionary] = group.filter(func(r: Dictionary) -> bool: return not played.has(str(r["key"])))
	if fresh.is_empty():
		for r: Dictionary in group:
			var i: int = played.find(str(r["key"]))
			if i >= 0:
				played.remove_at(i)
		fresh = group
	var r0: Dictionary = fresh[0]
	played.append(str(r0["key"]))
	return {"key": str(r0["key"]), "text": str(r0["text"])}


## A voiced line by key: {speaker, key, text} or {}.
static func voiced(unit: StringName, key: String) -> Dictionary:
	var speaker: String = String(unit).to_upper()
	for r: Dictionary in WritingTable.rows(VOICED):
		if str(r.get("speaker", "")) == speaker and str(r.get("key", "")) == key:
			return {"speaker": speaker, "key": key, "text": str(r.get("text", ""))}
	return {}


## Her reacting dawn line key, used instead of a normal dawn line when true, in this order: Breached;
## you did her ask; last night cost 10+ castle health; last night had 0 lost fights. "" = none.
static func reacting_dawn_key(run: RunState, breached: bool) -> String:
	if run.night <= 1:
		return ""
	if breached:
		return "dawn_breached"
	if run.last_night_ask_done:
		return "dawn_ask_done"
	if run.castle_lost_last_night >= 10:
		return "dawn_heavy_loss"
	if run.last_night_losses == 0:
		return "dawn_clean"
	return ""


## Her run-end line: a win by castle state, a loss by the night it fell on.
static func run_end_key(run: RunState) -> String:
	if run.won:
		match CastleState.state_of(run.castle_health, run.castle_max):
			CastleState.State.STRONG:
				return "run_won_strong"
			CastleState.State.DAMAGED:
				return "run_won_damaged"
			_:
				return "run_won_breached"
	if run.night <= 2:
		return "run_lost_early"
	return "run_lost_n3" if run.night == 3 else "run_lost_n4"


## A normal unit's Hang Out line from the pool of its first class (2 lines, picked by the day).
static func pool_line(u: UnitData, day: int) -> String:
	if u == null or u.classes.is_empty():
		return ""
	var cls: String = u.classes[0].display_name
	var group: Array[Dictionary] = WritingTable.rows("hang_out_pool.csv").filter(func(r: Dictionary) -> bool: return str(r.get("class", "")) == cls)
	if group.is_empty():
		return ""
	return str(group[day % group.size()].get("text", ""))


## The story text (writing/story.csv) by key.
static func story(key: String) -> String:
	return str(WritingTable.find("story.csv", "key", key).get("text", ""))
