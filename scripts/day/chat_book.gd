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
const SCENES: String = "scenes.csv"
## About this many words on one page of a heart scene.
const PAGE_WORDS: int = 90


static func key(u: UnitData, cfg: DayConfig, stage: int) -> String:
	return "chat_%s_%s%d" % [u.id, "heart" if BondRules.uses_hearts(cfg, u) else "step", stage]


## The chat's row ({} if it isn't written).
static func row(chat_key: String) -> Dictionary:
	if chat_key.begins_with("welcome_"):
		return WritingTable.find("welcome.csv", "key", chat_key)
	return WritingTable.find(FILE, "key", chat_key)


## Run 1, day 2 dawn: your partner's welcome chat plays once, first and outside the dawn max (GDD §7).
static func welcome_key(run: RunState, seen: PackedStringArray) -> String:
	if run.run_number != 1 or run.night != 2:
		return ""
	var k: String = "welcome_%s" % run.partner
	return k if not seen.has(k) and not row(k).is_empty() else ""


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
	var w: String = welcome_key(run, seen)
	if w != "":
		var q: PackedStringArray = _dawn_queue(run, seen)
		q.insert(0, w)
		return q
	return _dawn_queue(run, seen)


static func _dawn_queue(run: RunState, seen: PackedStringArray) -> PackedStringArray:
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
static func view(chat_key: String, content: ContentSet, mem: Dictionary = {}) -> Dictionary:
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
	if stage == "heart4" and u != null:
		var h4: String = heart4_sentence(u.id, mem)
		if h4 != "":
			text = h4 + " " + text
	var title: String = ("Heart %s" % stage.trim_prefix("heart")) if stage.begins_with("heart") else ("Step %s" % stage.trim_prefix("step"))
	if chat_key.begins_with("welcome_"):
		title = "Welcome"
	return {
		"key": chat_key, "unit": u, "name": u.display_name if u != null else "", "title": title,
		"note": note, "text": text,
		"replies": [str(r.get("reply_a", "")), str(r.get("reply_b", ""))],
		"answers": [str(r.get("answer_a", "")), str(r.get("answer_b", ""))],
		"scene": str(r.get("scene_sfw", "")),
		"pages": scene_pages(chat_key, mem),
	}


## The unit a chat belongs to.
static func unit_of(chat_key: String) -> StringName:
	return StringName(str(row(chat_key).get("unit", "")))


## What she remembers about you: the profile's heart memory plus this run's (when she is your partner).
## {"asks": {template: n}, "worries": {night_effect: n}, "h2": 0/1 or -1}.
static func memory(unit: StringName, profile: Profile, run: RunState = null) -> Dictionary:
	var asks: Dictionary = {}
	var worries: Dictionary = {}
	var h2: int = -1
	if profile != null:
		var m: Dictionary = profile.heart_memory.get(String(unit), {})
		asks = (m.get("asks", {}) as Dictionary).duplicate()
		worries = (m.get("worries", {}) as Dictionary).duplicate()
		h2 = int(m.get("h2", -1))
	if run != null and run.partner == unit:
		for a: int in run.ask_log:
			asks[str(a)] = int(asks.get(str(a), 0)) + 1
		for w: String in run.worry_log:
			worries[w] = int(worries.get(w, 0)) + 1
	return {"asks": asks, "worries": worries, "h2": h2}


## Her Heart 4 sentence: names the ask you did most with her (ties: lower template), else her general line.
static func heart4_sentence(unit: StringName, mem: Dictionary) -> String:
	var asks: Dictionary = mem.get("asks", {})
	var best: int = 0
	var n: int = 0
	for t: int in range(1, 7):
		var c: int = int(asks.get(str(t), 0))
		if c > n:
			n = c
			best = t
	if best > 0:
		var a: Dictionary = {}
		for r: Dictionary in WritingTable.rows("asks.csv"):
			if str(r.get("unit", "")) == String(unit) and int(r.get("template", 0)) == best:
				a = r
				break
		var line: String = str(WritingTable.find("heart_lines.csv", "key", "%s_h4_ask" % unit).get("text", ""))
		if not a.is_empty() and line != "":
			return line.replace("{ask}", str(a.get("short", "")))
	return str(WritingTable.find("heart_lines.csv", "key", "%s_h4_general" % unit).get("text", ""))


## The worry her Heart 4 scene resolves: the one you heard most with her; none or a tie: her main worry.
static func heart4_worry(unit: StringName, mem: Dictionary) -> String:
	var worries: Dictionary = mem.get("worries", {})
	var main: String = ""
	var order := PackedStringArray()
	for r: Dictionary in WritingTable.rows("quiet_word.csv"):
		if str(r.get("unit", "")) != String(unit):
			continue
		order.append(str(r.get("night_effect", "")))
		if str(r.get("main", "")) == "yes":
			main = str(r.get("night_effect", ""))
	var best: String = ""
	var n: int = 0
	var tie: bool = false
	for k: String in order:
		var c: int = int(worries.get(k, 0))
		if c > n:
			n = c
			best = k
			tie = false
		elif c > 0 and c == n:
			tie = true
	if best == "" or tie:
		best = main if main != "" else (order[0] if not order.is_empty() else "")
	return best


## The heart scene's text with the placeholders filled in ("" if this chat has no scene).
static func scene_text(chat_key: String, mem: Dictionary = {}) -> String:
	if not chat_key.begins_with("chat_"):
		return ""
	var r: Dictionary = WritingTable.find(SCENES, "key", "scene_" + chat_key.trim_prefix("chat_"))
	if r.is_empty():
		return ""
	var unit: String = str(r.get("unit", ""))
	var text: String = str(r.get("text", ""))
	if text.contains("{worry_passage}"):
		var w: String = heart4_worry(StringName(unit), mem)
		text = text.replace("{worry_passage}", str(WritingTable.find("heart4_worry.csv", "key", "h4w_%s_%s" % [unit, w]).get("text", "")))
	if text.contains("{recall}"):
		var which: String = "b" if int(mem.get("h2", -1)) == 1 else "a"
		text = text.replace("{recall}", str(WritingTable.find("heart_lines.csv", "key", "%s_h5_recall_%s" % [unit, which]).get("text", "")))
	return text


## The scene as pages for the talk scene (stage notes start a new page; about PAGE_WORDS words a page).
## The `[ADULT SCENE: ...]` mark is never shown: the content pack's text takes its place when it is on.
static func scene_pages(chat_key: String, mem: Dictionary = {}, adult: String = "") -> PackedStringArray:
	var pages := PackedStringArray()
	var text: String = scene_text(chat_key, mem)
	if text == "":
		return pages
	var cur := PackedStringArray()
	var words: int = 0
	for para: String in text.split("\n\n", false):
		var p: String = para.strip_edges()
		if p == "":
			continue
		if p.begins_with("[ADULT SCENE"):
			if adult == "":
				continue
			p = adult
		var note: bool = p.begins_with("[") and p.ends_with("]") and not p.begins_with("[Fade")
		var w: int = p.split(" ", false).size()
		if not cur.is_empty() and (note or words + w > PAGE_WORDS):
			pages.append("\n\n".join(cur))
			cur = PackedStringArray()
			words = 0
		cur.append(p)
		words += w
	if not cur.is_empty():
		pages.append("\n\n".join(cur))
	return pages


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
