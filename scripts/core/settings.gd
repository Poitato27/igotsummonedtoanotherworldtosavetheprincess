## Player settings (GDD §10), saved in user://settings.cfg (a ConfigFile), separate from saves.
## Settings only change how the game looks and feels. Nothing in combat/ or night/ reads them (a test
## checks); the night screen passes the one gameplay setting that changes a night (auto-place) into
## NightOptions, so it is part of the run log and replays stay exact.
class_name Settings
extends RefCounted

const PATH: String = "user://settings.cfg"
const BUSES: Array[String] = ["Master", "Music", "SFX", "UI", "Ambience", "Voice"]
## Text size x UI scale is capped at 175% (GDD §10).
const MAX_TEXT_PRODUCT: int = 17500
const SCALES: Array[int] = [100, 125, 150]
const PREP_TIMERS: Array[String] = ["Off", "75 s / 35 s", "90 s / 50 s"]

static var _current: Settings

# Audio (0-100)
var volume: Dictionary[String, int] = {"Master": 80, "Music": 70, "SFX": 80, "UI": 80, "Ambience": 70, "Voice": 90}
var mute_unfocused: bool = true
# Gameplay
var fight_speed: int = 1             # 1 or 2
var prep_timer: int = 1              # index in PREP_TIMERS
var result_auto: bool = true         # the fight result moves on by itself after 2 s
var auto_place: bool = true
var good_pick_glow: bool = true
# Controls
var hold_ms: int = 500               # 300-1000
var press_twice: bool = false
var button_legend: bool = true
var auto_pause: bool = true
# Look
var ui_scale: int = 100
var text_size: int = 100


static func current() -> Settings:
	if _current == null:
		_current = Settings.new()
		_current.load_file(PATH)
	return _current


## Text size options allowed with this UI scale (the others show greyed out).
static func text_allowed(ui: int, text: int) -> bool:
	return ui * text <= MAX_TEXT_PRODUCT


## Every allowed (UI scale, text size) pair: the screenshot test checks each one at 1280x800.
static func allowed_combos() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for ui: int in SCALES:
		for t: int in SCALES:
			if text_allowed(ui, t):
				out.append(Vector2i(ui, t))
	return out


## HUD text in pixels: base x UI scale x text size (body text 16 px at 100%).
func text_px(base: int) -> int:
	return maxi(13, FixedMath.floor_div(base * ui_scale * text_size + 5000, 10000))


## Headers and board labels follow the UI scale only.
func ui_px(base: int) -> int:
	return FixedMath.floor_div(base * ui_scale + 50, 100)


func set_ui_scale(v: int) -> void:
	ui_scale = v
	# Drop text size until the pair is allowed.
	while not text_allowed(ui_scale, text_size) and text_size > 100:
		text_size -= 25


func prep_seconds(first_fight: bool) -> int:
	match prep_timer:
		1:
			return 75 if first_fight else 35
		2:
			return 90 if first_fight else 50
	return 0


func apply_audio() -> void:
	for i: int in BUSES.size():
		var name: String = BUSES[i]
		var idx: int = AudioServer.get_bus_index(name)
		if idx < 0:
			AudioServer.add_bus()
			idx = AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, name)
			AudioServer.set_bus_send(idx, "Master")
		var v: int = volume.get(name, 80)
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.0001, float(v) / 100.0)))
		AudioServer.set_bus_mute(idx, v == 0)


func save_file(path: String = PATH) -> void:
	var c := ConfigFile.new()
	for k: String in volume:
		c.set_value("audio", k, volume[k])
	c.set_value("audio", "mute_unfocused", mute_unfocused)
	c.set_value("gameplay", "fight_speed", fight_speed)
	c.set_value("gameplay", "prep_timer", prep_timer)
	c.set_value("gameplay", "result_auto", result_auto)
	c.set_value("gameplay", "auto_place", auto_place)
	c.set_value("gameplay", "good_pick_glow", good_pick_glow)
	c.set_value("controls", "hold_ms", hold_ms)
	c.set_value("controls", "press_twice", press_twice)
	c.set_value("controls", "button_legend", button_legend)
	c.set_value("controls", "auto_pause", auto_pause)
	c.set_value("look", "ui_scale", ui_scale)
	c.set_value("look", "text_size", text_size)
	c.save(path)


func load_file(path: String = PATH) -> void:
	var c := ConfigFile.new()
	if c.load(path) != OK:
		return
	for k: String in volume.keys():
		volume[k] = clampi(int(c.get_value("audio", k, volume[k])), 0, 100)
	mute_unfocused = bool(c.get_value("audio", "mute_unfocused", mute_unfocused))
	fight_speed = clampi(int(c.get_value("gameplay", "fight_speed", fight_speed)), 1, 2)
	prep_timer = clampi(int(c.get_value("gameplay", "prep_timer", prep_timer)), 0, 2)
	result_auto = bool(c.get_value("gameplay", "result_auto", result_auto))
	auto_place = bool(c.get_value("gameplay", "auto_place", auto_place))
	good_pick_glow = bool(c.get_value("gameplay", "good_pick_glow", good_pick_glow))
	hold_ms = clampi(int(c.get_value("controls", "hold_ms", hold_ms)), 300, 1000)
	press_twice = bool(c.get_value("controls", "press_twice", press_twice))
	button_legend = bool(c.get_value("controls", "button_legend", button_legend))
	auto_pause = bool(c.get_value("controls", "auto_pause", auto_pause))
	var ui: int = int(c.get_value("look", "ui_scale", ui_scale))
	ui_scale = ui if SCALES.has(ui) else 100
	var t: int = int(c.get_value("look", "text_size", text_size))
	text_size = t if SCALES.has(t) else 100
	set_ui_scale(ui_scale)
