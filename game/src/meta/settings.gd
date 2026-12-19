## The player's settings (GDD section 10), saved to user://settings.json (SafeFile: temp file, then
## rename) and loaded at start. The Game autoload holds the one in use: Game.settings, and emits
## Game.settings_changed(key) after every change.
## Rows that can't work yet (voice volume before any line is voiced, the adult content toggle without its
## pack) are kept here but the Settings panel hides them.
class_name Settings
extends RefCounted

const PATH := "user://settings.json"
const VERSION: int = 1

## Fight speed choices (x1, x2, x4).
const SPEEDS: Array[float] = [1.0, 2.0, 4.0]
## Text size: normal, large.
const TEXT_SCALES: Dictionary = {&"normal": 1.0, &"large": 1.15}
## Where the adult content pack is looked for (GDD section 8, "Two layers"). Without it the toggle is hidden.
const ADULT_PACK_FILES: Array[String] = ["res://adult_pack.pck", "user://adult_pack.pck"]

## Team rings: yours and the enemy's. The color-blind set is blue and orange (no red and green), and
## board units add a shape to the ring (BoardUnit reads colorblind_rings).
const RING_PLAYER := Color("3a6fd8")
const RING_ENEMY := Color("c0392b")
const RING_PLAYER_CB := Color("2f6fe0")
const RING_ENEMY_CB := Color("f0a020")

## The keys, their defaults and their kinds. Unknown keys in the file are dropped, missing ones get these.
const DEFAULTS: Dictionary = {
	"fight_speed": 1.0,
	"fullscreen": false,
	"master_volume": 1.0,
	"music_volume": 0.8,
	"sfx_volume": 1.0,
	"voice_volume": 1.0,
	"text_size": "normal",
	"colorblind_rings": false,
	"reduced_motion": false,
	## After a fight: false = the result waits for a press (GDD default), true = it goes on by itself.
	"auto_continue": true,
	"adult_content": false,
	## Test switch (not on the Settings panel): gear in every run from night 1, before the Armory is built.
	## Set it in settings.json, or start the game with `-- gear`.
	"gear_every_run": false,
}

var path: String = PATH
var _values: Dictionary = DEFAULTS.duplicate()


static func load_or_new(p_path: String = PATH) -> Settings:
	var s := Settings.new()
	s.path = p_path
	var data: Variant = SafeFile.read_json(p_path)
	if data is Dictionary:
		s.from_dict(data)
	return s


func save() -> void:
	var d: Dictionary = to_dict()
	d["version"] = VERSION
	SafeFile.write_json(path, d, "\t")


func to_dict() -> Dictionary:
	return _values.duplicate()


func from_dict(d: Dictionary) -> void:
	for k: String in DEFAULTS:
		if d.has(k):
			set_value(k, d[k])


## Any setting by key (see DEFAULTS). Returns the default for an unknown key.
func get_value(key: String) -> Variant:
	return _values.get(key, DEFAULTS.get(key))


## Sets one setting, cleaned to its kind and range. Returns true when it changed. Does not save or apply:
## Game.set_setting() does both.
func set_value(key: String, value: Variant) -> bool:
	if not DEFAULTS.has(key):
		return false
	var v: Variant = _clean(key, value)
	if _values.get(key) == v:
		return false
	_values[key] = v
	return true


static func _clean(key: String, value: Variant) -> Variant:
	var def: Variant = DEFAULTS[key]
	match key:
		"fight_speed":
			# x0.5 is still allowed (the fight speed button may offer it); anything else snaps to x1..x4.
			return clampf(float(value), 0.5, 4.0)
		"master_volume", "music_volume", "sfx_volume", "voice_volume":
			return clampf(snappedf(float(value), 0.1), 0.0, 1.0)
		"text_size":
			var t: String = str(value)
			return t if TEXT_SCALES.has(StringName(t)) else String(def)
	if def is bool:
		return bool(value)
	return value


# ---------------------------------------------------------------- typed getters

func fight_speed() -> float:
	return float(get_value("fight_speed"))


func fullscreen() -> bool:
	return bool(get_value("fullscreen"))


func master_volume() -> float:
	return float(get_value("master_volume"))


func music_volume() -> float:
	return float(get_value("music_volume"))


func sfx_volume() -> float:
	return float(get_value("sfx_volume"))


func voice_volume() -> float:
	return float(get_value("voice_volume"))


func text_size() -> StringName:
	return StringName(str(get_value("text_size")))


## 1.0 for normal text, more for large (Period.text_scale).
func text_scale() -> float:
	return float(TEXT_SCALES.get(text_size(), 1.0))


func colorblind_rings() -> bool:
	return bool(get_value("colorblind_rings"))


## Reduced motion: screens skip shakes, pans and long fades when this is on.
func reduced_motion() -> bool:
	return bool(get_value("reduced_motion"))


## After a fight the result goes on by itself (true) or waits for a press (false, the default).
func auto_continue() -> bool:
	return bool(get_value("auto_continue"))


## The gear test switch: gear in every run (also on with the `gear` command line argument).
func gear_every_run() -> bool:
	return bool(get_value("gear_every_run")) or OS.get_cmdline_user_args().has("gear")


## The adult content toggle; only counts when the pack is there.
func adult_content() -> bool:
	return bool(get_value("adult_content")) and adult_pack_found()


## The ring color for your units or the enemy's, with color-blind rings on or off.
func ring_color(enemy: bool) -> Color:
	if colorblind_rings():
		return RING_ENEMY_CB if enemy else RING_PLAYER_CB
	return RING_ENEMY if enemy else RING_PLAYER


static func adult_pack_found() -> bool:
	for p: String in ADULT_PACK_FILES:
		if FileAccess.file_exists(p):
			return true
	return false
