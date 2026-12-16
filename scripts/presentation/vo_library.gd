## Reads audio/vo/vo_manifest.json (written by tools/voice/bake.py) and hands out voice lines by id.
## A line id is "<speaker lowercase>/<key>", e.g. "knight_commander/heart_1". Missing lines return null, so
## the game shows the text-only bark until the line is baked (voice is never required to progress).
class_name VoLibrary
extends RefCounted

const MANIFEST_PATH: String = "res://audio/vo/vo_manifest.json"
const VO_ROOT: String = "res://audio/vo/"
## GDD §7: a bark auto-dismisses after 3 s. With voice it stays until the line has finished, plus a beat.
const BARK_MIN_SECONDS: float = 3.0
const AFTER_LINE_SECONDS: float = 0.5

var _lines: Dictionary[String, Dictionary] = {}


func _init(manifest_path: String = MANIFEST_PATH) -> void:
	if not FileAccess.file_exists(manifest_path):
		return
	var text: String = FileAccess.get_file_as_string(manifest_path)
	var data: Variant = JSON.parse_string(text)
	if data is Dictionary:
		for id: String in (data as Dictionary).keys():
			var entry: Variant = (data as Dictionary)[id]
			if entry is Dictionary:
				_lines[id] = entry as Dictionary


static func line_id(speaker: String, key: String) -> String:
	return "%s/%s" % [speaker.to_lower(), key]


func has_line(id: String) -> bool:
	return _lines.has(id)


func stream(id: String) -> AudioStream:
	if not _lines.has(id):
		return null
	var path: String = VO_ROOT + String(_lines[id].get("file", ""))
	return load(path) as AudioStream if ResourceLoader.exists(path) else null


func text(id: String) -> String:
	return String(_lines.get(id, {}).get("text", ""))


func seconds(id: String) -> float:
	return float(_lines.get(id, {}).get("sec", 0.0))


## Mouth track: one bool per 1/fps second, true = mouth open. Empty when the line has none.
func mouth_track(id: String) -> PackedByteArray:
	var out := PackedByteArray()
	var track: String = String(_lines.get(id, {}).get("mouth", ""))
	for c: String in track:
		out.append(1 if c == "1" else 0)
	return out


func mouth_fps(id: String) -> float:
	return float(_lines.get(id, {}).get("mouth_fps", 20))


## How long the bark box stays up: Settings "bark display time" multiplier on the 3 s base, but never shorter
## than the voice line itself.
func bark_seconds(id: String, display_multiplier: float = 1.0) -> float:
	var base: float = BARK_MIN_SECONDS * display_multiplier
	if not _lines.has(id):
		return base
	return maxf(base, seconds(id) + AFTER_LINE_SECONDS)
