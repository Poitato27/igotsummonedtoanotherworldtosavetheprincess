## Writer text the game plays as scenes or single lines, all optional JSON files in game/data/text/
## (see game/data/text/README.md). A missing file or a missing entry is fine: the game says so plainly or
## shows nothing. Also keeps a small record of story scenes you've seen (user://story_seen.json), for the
## arrival scene and the Gallery.
class_name StoryText
extends RefCounted

const DIR := "res://data/text/"
const HEARTS := "hearts.json"
const ARRIVAL := "arrival.json"
const RUN_END := "run_end_lines.json"
const UNIT_CHATS := "unit_chats.json"
const DAWN := "dawn_lines.json"
const SEEN_PATH := "user://story_seen.json"
## What a heart scene shows when the writer hasn't written it yet.
const NOT_WRITTEN := "This scene comes in a later update."

## File name -> parsed JSON (null when the file isn't there).
static var _cache: Dictionary = {}
## Tests point this somewhere else (or to "" to keep it in memory only).
static var seen_path: String = SEEN_PATH
static var _seen: Dictionary = {}
static var _seen_loaded: bool = false


## The parsed file, or null when it's missing or broken.
static func data(file: String) -> Variant:
	if not _cache.has(file):
		var path: String = DIR + file
		var parsed: Variant = null
		if FileAccess.file_exists(path):
			parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		_cache[file] = parsed
	return _cache[file]


## Tests: use this data for a file instead of reading it (null = no file).
static func set_data(file: String, d: Variant) -> void:
	_cache[file] = d


static func clear_cache() -> void:
	_cache.clear()


## One line of a scene: {"who": String (a unit id, "you", or "" for the narrator), "line": String}, plus
## "face" (smile, laugh, shy, sad, angry, surprised) when the writer picked her face for the beat.
## Accepts plain strings too (narrator lines). An adult beat ({"adult": "[ADULT SCENE: ...]"}, Hearts 3-5) is a
## placeholder for the adult content pack, so the base game leaves it out and the scene runs from its setup
## straight to the morning after.
static func lines_from(list: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not (list is Array):
		return out
	for e: Variant in list:
		if e is Dictionary:
			if (e as Dictionary).has("adult"):
				continue
			var line: String = String((e as Dictionary).get("line", (e as Dictionary).get("text", "")))
			if line != "":
				var beat := {"who": String((e as Dictionary).get("who", "")), "line": line}
				if (e as Dictionary).has("face"):
					beat["face"] = String((e as Dictionary)["face"])
				out.append(beat)
		elif e is String and String(e) != "":
			out.append({"who": "", "line": String(e)})
	return out


## The name shown above a line: a unit's short name, "You", or "" for the narrator.
static func speaker_name(who: String) -> String:
	if who == "" or who == "narrator":
		return ""
	if who == "you" or who == "player":
		return "You"
	var c: Variant = Game.get("content")
	if c is ContentSet:
		var d: UnitData = (c as ContentSet).unit_by_id(StringName(who))
		if d != null:
			return d.short_name
	return who.capitalize()


# ---------------------------------------------------------------- hearts

static func _hearts_root() -> Dictionary:
	var d: Variant = data(HEARTS)
	if d is Dictionary:
		var h: Variant = (d as Dictionary).get("hearts", d)
		if h is Dictionary:
			return h
	return {}


## Heart n of this heroine, or an empty list when it isn't written yet.
static func heart(id: StringName, n: int) -> Array[Dictionary]:
	var h: Variant = _hearts_root().get(String(id), {})
	if h is Dictionary:
		return lines_from((h as Dictionary).get(str(n), []))
	return []


static func has_heart(id: StringName, n: int) -> bool:
	return not heart(id, n).is_empty()


# ---------------------------------------------------------------- arrival

## The arrival scene before night 0 of your first run, or empty.
static func arrival() -> Array[Dictionary]:
	var d: Variant = data(ARRIVAL)
	if d is Dictionary:
		d = (d as Dictionary).get("beats", (d as Dictionary).get("lines", []))
	return lines_from(d)


# ---------------------------------------------------------------- run end, dawn, unit chats

## The advisor's run end line from the writer's file, or "" when there is none.
static func run_end_line(id: StringName, won: bool) -> String:
	var d: Variant = data(RUN_END)
	if d is Dictionary and (d as Dictionary).has("lines") and (d as Dictionary)["lines"] is Dictionary:
		d = (d as Dictionary)["lines"]
	if not (d is Dictionary):
		return ""
	var e: Variant = (d as Dictionary).get(String(id), null)
	if e is Dictionary:
		var l: Variant = (e as Dictionary).get("won" if won else "lost", "")
		if l is Array and not (l as Array).is_empty():
			l = (l as Array)[0]
		return String(l) if l is String else ""
	return ""


## A dawn line for one of these heroines (on your board), or {} when there is no file. `mood` is the key
## that fits last night best ("breached", "clean", "big_loss"); any heroine's "any" lines are used when
## her mood key has none. Returns {"who": id, "line": text}.
static func dawn_line(ids: Array[StringName], mood: String, rng: RandomNumberGenerator) -> Dictionary:
	var d: Variant = data(DAWN)
	if d is Dictionary and (d as Dictionary).get("lines") is Dictionary:
		d = (d as Dictionary)["lines"]
	if not (d is Dictionary) or ids.is_empty():
		return {}
	var options: Array[Dictionary] = []
	for id: StringName in ids:
		var e: Variant = (d as Dictionary).get(String(id), null)
		var pool: Array = []
		if e is Array:
			pool = e
		elif e is Dictionary:
			# The writer's keys: breached, heavy_loss, clean, plain (first match wins); "big_loss" and "any" are
			# older names for heavy_loss and plain.
			var keys: Array[String] = [mood]
			if mood == "big_loss":
				keys.append("heavy_loss")
			keys.append_array(["plain", "any"])
			for k: String in keys:
				var m: Variant = (e as Dictionary).get(k, [])
				if k != "" and m is Array and not (m as Array).is_empty():
					pool = m
					break
		for l: Variant in pool:
			if l is String and String(l) != "":
				options.append({"who": String(id), "line": String(l)})
	if options.is_empty():
		return {}
	return options[rng.randi_range(0, options.size() - 1)]


## Chats of a unit that isn't a heroine (one per bond step), from unit_chats.json.
static func has_unit_chats() -> bool:
	var d: Variant = data(UNIT_CHATS)
	return d is Dictionary and not _chats_root().is_empty()


static func _chats_root() -> Dictionary:
	var d: Variant = data(UNIT_CHATS)
	if d is Dictionary:
		var c: Variant = (d as Dictionary).get("chats", d)
		if c is Dictionary:
			return c
	return {}


## Chat for bond step n (1 or 2) of this unit, or empty.
static func unit_chat(id: StringName, n: int) -> Array[Dictionary]:
	var u: Variant = _chats_root().get(String(id), {})
	if u is Dictionary:
		var c: Variant = (u as Dictionary).get(str(n), [])
		if c is String:
			c = [c]   # the writer's chats are one narrated line each
		return lines_from(c)
	if u is Array and n >= 1 and n <= (u as Array).size():
		return lines_from((u as Array)[n - 1])
	return []


# ---------------------------------------------------------------- seen

static func _load_seen() -> void:
	if _seen_loaded:
		return
	_seen_loaded = true
	if seen_path == "" or not FileAccess.file_exists(seen_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(seen_path))
	if parsed is Dictionary:
		_seen = parsed


static func seen(key: String) -> bool:
	_load_seen()
	return bool(_seen.get(key, false))


static func mark_seen(key: String) -> void:
	_load_seen()
	_seen[key] = true
	if seen_path != "":
		var f := FileAccess.open(seen_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(_seen, "\t"))


## Forget everything (tests).
static func reset(path: String = "") -> void:
	_seen = {}
	seen_path = path
	_seen_loaded = true
	_cache.clear()


## Tests: act as if the writer had written none of the optional files.
static func no_files() -> void:
	WhyLine.set_voices(null)
	for f: String in [HEARTS, ARRIVAL, RUN_END, UNIT_CHATS, DAWN]:
		_cache[f] = null
