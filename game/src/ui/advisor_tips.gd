## Picks the advisor's tip for the day screen from data/text/advisor_tips.json, following the
## rules in data/text/README.md (must keys first, then a random pool key; texts with `needs` only
## when that buy is in Ready to buy).
class_name AdvisorTips
extends RefCounted

const PATH := "res://data/text/advisor_tips.json"

static var _data: Dictionary


static func data() -> Dictionary:
	if _data.is_empty() and FileAccess.file_exists(PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_data = parsed
	return _data


static func matching_keys(run: RunState) -> Dictionary:
	var n: int = run.night
	var must: Array[String] = []
	var pool: Array[String] = []
	var et: EnemyTypeData = run.enemy_type_for(n)
	var et_id: String = String(et.id) if et != null else ""
	if n == 10:
		must.append("boss_malgrave")
	if n == 5 and et_id != "":
		must.append("boss_" + et_id)
	var hp_pm: int = run.castle_health * 1000 / maxi(1, run.castle_max)
	if hp_pm <= 370:
		must.append("castle_breached")
	if n == 1:
		must.append("first_day")
	if run.night_kind(n) == &"hard":
		pool.append("hard_night")
	if n < 10 and (run.night_kind(n + 1) == &"hard" or run.night_kind(n + 1) == &"boss" or run.night_kind(n + 1) == &"final"):
		pool.append("hard_tomorrow")
	if et_id != "":
		pool.append("enemy_" + et_id)
	for m: NightModifierData in run.modifiers_for(n):
		pool.append("mod_" + String(m.id))
	if run.gold < 10:
		pool.append("gold_low")
	if hp_pm < 750 and hp_pm > 370:
		pool.append("castle_damaged")
	var pace: int = 1 if n >= 7 else (2 if n >= 4 else (3 if n >= 2 else 0))
	if pace > 0 and run.keep_tier <= 4 - pace and run.keep_price() > 0 and run.gold >= run.keep_price():
		pool.append("keep_behind")
	return {"must": must, "pool": pool}


## Today's tip for this run's advisor ("" if there's no text file).
static func pick(run: RunState, rng: RandomNumberGenerator) -> String:
	var d: Dictionary = data()
	if d.is_empty():
		return ""
	var tips: Dictionary = d.get("tips", {}).get(String(run.advisor), {})
	if tips.is_empty():
		return ""
	var keys: Dictionary = matching_keys(run)
	var key: String = ""
	for k: String in keys["must"]:
		if tips.has(k):
			key = k
			break
	if key == "":
		var pool: Array[String] = []
		for k: String in keys["pool"]:
			if tips.has(k):
				pool.append(k)
		if pool.is_empty():
			return ""
		key = pool[rng.randi() % pool.size()]
	var ready: Dictionary = {}
	for b: DayBuy in run.ready_to_buy():
		ready[String(b.id)] = true
	var usable: Array[String] = []
	for t: Dictionary in tips[key]:
		if not t.has("needs") or ready.has(String(t["needs"])):
			usable.append(String(t["text"]))
	if usable.is_empty():
		return ""
	return usable[rng.randi() % usable.size()]
