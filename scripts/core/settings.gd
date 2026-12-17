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
const WINDOW_MODES: Array[String] = ["Windowed", "Borderless", "Fullscreen"]
const FPS_CAPS: Array[int] = [30, 60, 90, 120, 0]   # 0 = unlimited
const DEADZONES: Array[int] = [10, 20, 30, 40, 50, 60]   # percent
const STICK_ACTIONS: Array[StringName] = [InputActions.STICK_LEFT, InputActions.STICK_RIGHT, InputActions.STICK_UP, InputActions.STICK_DOWN]

static var _current: Settings

# Audio (0-100)
var volume: Dictionary[String, int] = {"Master": 80, "Music": 70, "SFX": 80, "UI": 80, "Ambience": 70, "Voice": 90}
var mute_unfocused: bool = true
var voice_on: bool = true            # her voiced lines (subtitles always show)
# Gameplay
var fight_speed: int = 1             # 0 = x0.5, 1 = x1, 2 = x2
var prep_timer: int = 1              # index in PREP_TIMERS
var result_auto: bool = true         # the fight result moves on by itself (false = wait for A)
var result_longer: bool = false      # moves on after 4 s / 6 s instead of 2 s / 3.5 s
var auto_place: bool = true
var good_pick_glow: bool = true
var confirm_sell_2star: bool = false # selling a 2★ or 3★ unit asks once more
var cursor_repeat: int = 1           # cursor repeat speed: 0 slow, 1 normal, 2 fast
var advice: int = 0                  # her advice: 0 = on for runs 1-5, 1 = always on, 2 = off
var partner_lines: int = 0           # 0 = all, 1 = fewer (dawn and run end only), 2 = off
var line_time_pm: int = 1000         # Line display time: 1000 / 1500 / 2000 (x1, x1.5, x2)
var skip_scenes: bool = false        # chats and scenes don't play by themselves (they stay in the Gallery)
var hide_gallery: bool = false       # no Gallery on the title menu
# Controls
var hold_ms: int = 500               # 300-1000
var press_twice: bool = false
var twice_ms: int = 500              # press-twice window: 500 / 1000 / 1500
var button_legend: bool = true
var auto_pause: bool = true
var deadzone: int = 50               # percent, one of DEADZONES
## Moved buttons only (KeyBindings.changed()); empty = the default map.
var bindings: Dictionary[String, String] = {}
# Video
var window_mode: int = 0             # index in WINDOW_MODES
var vsync: bool = true
var fps_cap: int = 4                 # index in FPS_CAPS (4 = unlimited)
# Look
var ui_scale: int = 100
var text_size: int = 100
var reduced_motion: bool = false     # her cut-in off, the hub painting stops moving, no slides
## Adult content (GDD §10): only shown when the content pack is installed; off by default. Turning it
## on confirms once that you are 18 or older (adult_confirmed).
var adult_content: bool = false
var adult_confirmed: bool = false


static func current() -> Settings:
	if _current == null:
		_current = Settings.new()
		_current.load_file(PATH)
		_current.apply_controls()
		_current.apply_video()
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
## Cursor repeat: seconds before the first repeat and between repeats.
func repeat_times() -> Vector2:
	return [Vector2(0.45, 0.16), Vector2(0.35, 0.11), Vector2(0.25, 0.07)][cursor_repeat]


## Line display time as a factor for ReadingTime.
func line_time() -> float:
	return float(line_time_pm) / 1000.0  # lint:float


## Partner lines: "all" shows every line; "fewer" only dawn and run end; "off" none.
func shows_line(kind: String) -> bool:
	if partner_lines == 0:
		return true
	return partner_lines == 1 and (kind == "dawn" or kind == "run_end")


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


## Button map and stick deadzone. Settings are not read by night/ or combat/: InputMap is.
func apply_controls() -> void:
	KeyBindings.apply(bindings)
	for a: StringName in STICK_ACTIONS:
		if InputMap.has_action(a):
			InputMap.action_set_deadzone(a, float(deadzone) / 100.0)


## Saves the button map the player has now.
func store_bindings() -> void:
	bindings = KeyBindings.changed()


## Window mode, VSync and FPS cap. Does nothing headless (tests, sims).
func apply_video() -> void:
	Engine.max_fps = FPS_CAPS[fps_cap]
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	match window_mode:
		0:
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		1:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		2:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)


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
	c.set_value("audio", "voice_on", voice_on)
	c.set_value("gameplay", "fight_speed", fight_speed)
	c.set_value("gameplay", "prep_timer", prep_timer)
	c.set_value("gameplay", "result_auto", result_auto)
	c.set_value("gameplay", "auto_place", auto_place)
	c.set_value("gameplay", "good_pick_glow", good_pick_glow)
	c.set_value("gameplay", "advice", advice)
	c.set_value("gameplay", "confirm_sell_2star", confirm_sell_2star)
	c.set_value("controls", "cursor_repeat", cursor_repeat)
	c.set_value("gameplay", "result_longer", result_longer)
	c.set_value("gameplay", "partner_lines", partner_lines)
	c.set_value("gameplay", "line_time_pm", line_time_pm)
	c.set_value("content", "skip_scenes", skip_scenes)
	c.set_value("content", "hide_gallery", hide_gallery)
	c.set_value("controls", "twice_ms", twice_ms)
	c.set_value("look", "reduced_motion", reduced_motion)
	c.set_value("controls", "hold_ms", hold_ms)
	c.set_value("controls", "press_twice", press_twice)
	c.set_value("controls", "button_legend", button_legend)
	c.set_value("controls", "auto_pause", auto_pause)
	c.set_value("controls", "deadzone", deadzone)
	for k: String in bindings:
		c.set_value("bindings", k, bindings[k])
	c.set_value("video", "window_mode", window_mode)
	c.set_value("video", "vsync", vsync)
	c.set_value("video", "fps_cap", fps_cap)
	c.set_value("look", "ui_scale", ui_scale)
	c.set_value("look", "text_size", text_size)
	c.set_value("content", "adult_content", adult_content)
	c.set_value("content", "adult_confirmed", adult_confirmed)
	c.save(path)


func load_file(path: String = PATH) -> void:
	var c := ConfigFile.new()
	if c.load(path) != OK:
		return
	for k: String in volume.keys():
		volume[k] = clampi(int(c.get_value("audio", k, volume[k])), 0, 100)
	mute_unfocused = bool(c.get_value("audio", "mute_unfocused", mute_unfocused))
	fight_speed = clampi(int(c.get_value("gameplay", "fight_speed", fight_speed)), 0, 2)
	prep_timer = clampi(int(c.get_value("gameplay", "prep_timer", prep_timer)), 0, 2)
	result_auto = bool(c.get_value("gameplay", "result_auto", result_auto))
	auto_place = bool(c.get_value("gameplay", "auto_place", auto_place))
	good_pick_glow = bool(c.get_value("gameplay", "good_pick_glow", good_pick_glow))
	advice = clampi(int(c.get_value("gameplay", "advice", advice)), 0, 2)
	confirm_sell_2star = bool(c.get_value("gameplay", "confirm_sell_2star", confirm_sell_2star))
	cursor_repeat = clampi(int(c.get_value("controls", "cursor_repeat", cursor_repeat)), 0, 2)
	voice_on = bool(c.get_value("audio", "voice_on", voice_on))
	result_longer = bool(c.get_value("gameplay", "result_longer", result_longer))
	partner_lines = clampi(int(c.get_value("gameplay", "partner_lines", partner_lines)), 0, 2)
	var lt: int = int(c.get_value("gameplay", "line_time_pm", line_time_pm))
	line_time_pm = lt if [1000, 1500, 2000].has(lt) else 1000
	skip_scenes = bool(c.get_value("content", "skip_scenes", skip_scenes))
	hide_gallery = bool(c.get_value("content", "hide_gallery", hide_gallery))
	var tw: int = int(c.get_value("controls", "twice_ms", twice_ms))
	twice_ms = tw if [500, 1000, 1500].has(tw) else 500
	reduced_motion = bool(c.get_value("look", "reduced_motion", reduced_motion))
	hold_ms = clampi(int(c.get_value("controls", "hold_ms", hold_ms)), 300, 1000)
	press_twice = bool(c.get_value("controls", "press_twice", press_twice))
	button_legend = bool(c.get_value("controls", "button_legend", button_legend))
	auto_pause = bool(c.get_value("controls", "auto_pause", auto_pause))
	var dz: int = int(c.get_value("controls", "deadzone", deadzone))
	deadzone = dz if DEADZONES.has(dz) else 50
	bindings.clear()
	if c.has_section("bindings"):
		for k: String in c.get_section_keys("bindings"):
			bindings[k] = String(c.get_value("bindings", k, ""))
	window_mode = clampi(int(c.get_value("video", "window_mode", window_mode)), 0, WINDOW_MODES.size() - 1)
	vsync = bool(c.get_value("video", "vsync", vsync))
	fps_cap = clampi(int(c.get_value("video", "fps_cap", fps_cap)), 0, FPS_CAPS.size() - 1)
	var ui: int = int(c.get_value("look", "ui_scale", ui_scale))
	ui_scale = ui if SCALES.has(ui) else 100
	var t: int = int(c.get_value("look", "text_size", text_size))
	text_size = t if SCALES.has(t) else 100
	adult_confirmed = bool(c.get_value("content", "adult_confirmed", false))
	adult_content = adult_confirmed and bool(c.get_value("content", "adult_content", false))
	set_ui_scale(ui_scale)
