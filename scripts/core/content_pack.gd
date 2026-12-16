## The adult content pack (GDD §8, §10): a separate download, built in M8. The base game never holds
## explicit content. The pack is `adult_pack.pck` next to the game's .exe; when it is there it is mounted
## and must hold `res://adult_pack/manifest.json`. Its scene texts are in `res://adult_pack/scenes.csv`
## (key,scene). Settings shows "Adult content" only when the pack is installed; it is off by default.
class_name ContentPack
extends RefCounted

const PCK_NAME: String = "adult_pack.pck"
const MANIFEST: String = "res://adult_pack/manifest.json"
const SCENES: String = "res://adult_pack/scenes.csv"

## Tests can force the answer: -1 = look, 0 = not installed, 1 = installed.
static var force: int = -1
static var _checked: bool = false
static var _installed: bool = false
static var _scenes: Dictionary = {}


## Is the pack installed? Looks once per game start.
static func installed() -> bool:
	if force >= 0:
		return force == 1
	if not _checked:
		_checked = true
		var pck: String = OS.get_executable_path().get_base_dir().path_join(PCK_NAME)
		if FileAccess.file_exists(pck):
			ProjectSettings.load_resource_pack(pck, false)
		_installed = FileAccess.file_exists(MANIFEST)
	return _installed


## Is adult content shown right now (pack installed and the setting on)?
static func adult_on(s: Settings) -> bool:
	return installed() and s.adult_content


## The pack's scene text for a chat key ("" when there is none: the SFW scene shows).
static func scene_text(chat_key: String) -> String:
	if not installed():
		return ""
	if _scenes.is_empty() and FileAccess.file_exists(SCENES):
		var f := FileAccess.open(SCENES, FileAccess.READ)
		f.get_csv_line()
		while not f.eof_reached():
			var row: PackedStringArray = f.get_csv_line()
			if row.size() >= 2:
				_scenes[row[0]] = row[1]
	return str(_scenes.get(chat_key, ""))
