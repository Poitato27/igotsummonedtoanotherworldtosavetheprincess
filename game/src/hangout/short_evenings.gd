## Short evenings (game/data/text/short_evenings.json): what a Hang Out plays when no heart is ready.
## Picked at random, never one this unit saw in its last 3 Hang Outs. The last few per unit are kept in
## user://hangout.json so they carry over between runs.
class_name ShortEvenings
extends RefCounted

const PATH := "res://data/text/short_evenings.json"
const RECENT_PATH := "user://hangout.json"
const KEEP: int = 3

static var _evenings: Array = []
## Unit id -> Array of evening ids, newest last. Loaded on first use.
static var recent: Dictionary = {}
static var _recent_loaded: bool = false
## Tests point this somewhere else (or to "" to keep it in memory only).
static var recent_path: String = RECENT_PATH


static func all() -> Array:
	if _evenings.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_evenings = (parsed as Dictionary).get("evenings", [])
	return _evenings


## A random evening this unit hasn't seen in its last 3. {"id": String, "lines": Array of String}.
static func pick(id: StringName, rng: RandomNumberGenerator, seen: Array = []) -> Dictionary:
	var pool: Array = []
	for e: Variant in all():
		if not seen.has(String((e as Dictionary).get("id", ""))):
			pool.append(e)
	if pool.is_empty():
		pool = all()
	if pool.is_empty():
		return {"id": "", "lines": ["You spend a quiet evening with {name}."]}
	return pool[rng.randi_range(0, pool.size() - 1)]


## The lines with {name} filled in.
static func lines_for(evening: Dictionary, short_name: String) -> Array[String]:
	var out: Array[String] = []
	for l: Variant in evening.get("lines", []):
		out.append(String(l).replace("{name}", short_name))
	return out


static func seen_by(id: StringName) -> Array:
	_load_recent()
	return recent.get(String(id), [])


## Picks one for this unit and remembers it.
static func pick_for(id: StringName, rng: RandomNumberGenerator) -> Dictionary:
	var e: Dictionary = pick(id, rng, seen_by(id))
	remember(id, String(e.get("id", "")))
	return e


static func remember(id: StringName, evening_id: String) -> void:
	_load_recent()
	var list: Array = recent.get(String(id), []).duplicate()
	list.append(evening_id)
	while list.size() > KEEP:
		list.pop_front()
	recent[String(id)] = list
	if recent_path != "":
		var f := FileAccess.open(recent_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify({"recent_evenings": recent}, "\t"))


static func _load_recent() -> void:
	if _recent_loaded:
		return
	_recent_loaded = true
	if recent_path == "" or not FileAccess.file_exists(recent_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(recent_path))
	if parsed is Dictionary and (parsed as Dictionary).get("recent_evenings") is Dictionary:
		recent = (parsed as Dictionary)["recent_evenings"]


## Forget everything (tests).
static func reset(path: String = "") -> void:
	recent = {}
	recent_path = path
	_recent_loaded = true
