## Reads audio/audio_manifest.json (written by tools/audio/bake.py and tools/audio/add.py) and answers
## "which file, which bus, how loud, how many at once" for every sound id. No nodes, so tests can use it.
##
## Sections: "sfx" (one-shots, including stingers on the Music bus), "music" (loops), "ambience" (loops).
## A missing id or file is never an error in the game: the sound just doesn't play.
class_name SoundBank
extends RefCounted

const MANIFEST_PATH: String = "res://audio/audio_manifest.json"
const ROOT: String = "res://audio/"
const SECTIONS: Array[String] = ["sfx", "music", "ambience"]

var _entries: Dictionary[String, Dictionary] = {}
var _section: Dictionary[String, String] = {}
var _streams: Dictionary[String, AudioStream] = {}


func _init(manifest_path: String = MANIFEST_PATH) -> void:
	if not FileAccess.file_exists(manifest_path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
	if not data is Dictionary:
		return
	for sec: String in SECTIONS:
		var part: Variant = (data as Dictionary).get(sec, {})
		if not part is Dictionary:
			continue
		for id: String in (part as Dictionary).keys():
			var e: Variant = (part as Dictionary)[id]
			if e is Dictionary:
				_entries[id] = e as Dictionary
				_section[id] = sec


func has(id: String) -> bool:
	return _entries.has(id)


func ids(section: String = "") -> Array[String]:
	var out: Array[String] = []
	for id: String in _entries.keys():
		if section == "" or _section[id] == section:
			out.append(id)
	out.sort()
	return out


func section(id: String) -> String:
	return _section.get(id, "")


func path(id: String) -> String:
	return ROOT + String(_entries.get(id, {}).get("file", ""))


func bus(id: String) -> String:
	return String(_entries.get(id, {}).get("bus", "SFX"))


func volume_db(id: String) -> float:
	return float(_entries.get(id, {}).get("db", 0.0))


func seconds(id: String) -> float:
	return float(_entries.get(id, {}).get("sec", 0.0))


func max_voices(id: String) -> int:
	return int(_entries.get(id, {}).get("max", 3))


func gap_ms(id: String) -> int:
	return int(_entries.get(id, {}).get("gap_ms", 30))


func loops(id: String) -> bool:
	return bool(_entries.get(id, {}).get("loop", false))


## A stinger is a one-shot on the Music bus (win, lose, night horn): music dips while it plays.
func is_stinger(id: String) -> bool:
	return section(id) == "sfx" and bus(id) == "Music"


## The stream, loaded once and kept. Loops get their loop flag here, so the .import files can stay default.
func stream(id: String) -> AudioStream:
	if _streams.has(id):
		return _streams[id]
	var p: String = path(id)
	if not has(id) or not ResourceLoader.exists(p):
		return null
	var s: AudioStream = load(p) as AudioStream
	if s != null and loops(id):
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
		elif s is AudioStreamWAV:
			var w := s as AudioStreamWAV
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(w.get_length() * w.mix_rate)
	_streams[id] = s
	return s
