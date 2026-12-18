## Settings v1 (GDD §10, M2a): volume, fight speed, prep timer, UI scale, text size (text size x UI
## scale max 175%: the other sizes show greyed), hold-or-tap, auto-pause, button legend, plus the
## gameplay toggles the night already uses. Every change is saved at once to user://settings.cfg.
## M3 adds the Controls page (full button remapping), stick deadzone, window mode, VSync, FPS cap
## and "Show tips again".
class_name SettingsMenu
extends MenuList

signal changed_look

var _s: Settings
var _text_row: Row
var _controls: ControlsMenu


func _ready() -> void:
	_s = Settings.current()
	title = "SETTINGS"
	footer = "◀ ▶ change · {B} back · saved at once"
	var pct: PackedStringArray = PackedStringArray()
	for v: int in range(0, 101, 10):
		pct.append("%d" % v)
	for bus: String in Settings.BUSES:
		var b: String = bus
		add_choice("%s volume" % ("Sound effects" if b == "SFX" else b), pct, floori(_s.volume[b] / 10.0),
			func(i: int) -> void: _s.volume[b] = i * 10; _save(); Audio.preview(b), "0-100. Voice is for your partner's lines.")
	add_choice("Voice", PackedStringArray(["On", "Off"]), 0 if _s.voice_on else 1,
		func(i: int) -> void: _s.voice_on = i == 0; _save(), "Her spoken lines. The words always show on screen.")
	add_choice("Fight speed", PackedStringArray(["x0.5", "x1", "x2"]), _s.fight_speed,
		func(i: int) -> void: _s.fight_speed = i; _save(), "Speed at the start of each fight. R2 still switches it.")
	add_choice("Prep timer", PackedStringArray(Settings.PREP_TIMERS), _s.prep_timer,
		func(i: int) -> void: _s.prep_timer = i; _save(), "First fight / later fights. Soft: it never starts a fight for you.")
	add_choice("UI scale", PackedStringArray(["100%", "125%", "150%"]), Settings.SCALES.find(_s.ui_scale),
		func(i: int) -> void: _s.set_ui_scale(Settings.SCALES[i]); _text_row.index = Settings.SCALES.find(_s.text_size); _save(), "Steam Deck: 125% is a good start.")
	_text_row = add_choice("Text size", PackedStringArray(["100%", "125%", "150%"]), Settings.SCALES.find(_s.text_size),
		func(i: int) -> void: _s.text_size = Settings.SCALES[i]; _save(), "Text size x UI scale can't go over 175%. Greyed sizes would.",
		func(i: int) -> bool: return not Settings.text_allowed(_s.ui_scale, Settings.SCALES[i]))
	var holds: PackedStringArray = PackedStringArray()
	for ms: int in range(300, 1001, 100):
		holds.append("%.1f s" % (ms / 1000.0))
	add_choice("Hold time", holds, floori((_s.hold_ms - 300) / 100.0),
		func(i: int) -> void: _s.hold_ms = 300 + i * 100; _save(), "How long to hold Y (sell) and R2 (Ready).")
	add_choice("Hold or press twice", PackedStringArray(["Hold", "Press twice"]), 1 if _s.press_twice else 0,
		func(i: int) -> void: _s.press_twice = i == 1; _save(), "Press twice: Y twice sells, R2 twice is Ready.")
	add_choice("Press-twice time", PackedStringArray(["0.5 s", "1.0 s", "1.5 s"]), [500, 1000, 1500].find(_s.twice_ms),
		func(i: int) -> void: _s.twice_ms = [500, 1000, 1500][i]; _save(), "How long you have for the second press.")
	add_choice("Auto-pause", PackedStringArray(["On", "Off"]), 0 if _s.auto_pause else 1,
		func(i: int) -> void: _s.auto_pause = i == 0; _save(), "Pause when the window loses focus or the controller drops.")
	add_choice("Button legend", PackedStringArray(["On", "Off"]), 0 if _s.button_legend else 1,
		func(i: int) -> void: _s.button_legend = i == 0; _save(), "Shows the buttons that work right now.")
	add_choice("Fight result", PackedStringArray(["Moves on (2 s)", "Longer (4 s)", "Wait for A"]), 2 if not _s.result_auto else (1 if _s.result_longer else 0),
		func(i: int) -> void: _s.result_auto = i != 2; _s.result_longer = i == 1; _save(), "Long text always stays up long enough to read.")
	add_choice("Line display time", PackedStringArray(["x1", "x1.5", "x2"]), [1000, 1500, 2000].find(_s.line_time_pm),
		func(i: int) -> void: _s.line_time_pm = [1000, 1500, 2000][i]; _save(), "How long lines and results stay up before they move on.")
	add_choice("Partner lines", PackedStringArray(["All", "Fewer", "Off"]), _s.partner_lines,
		func(i: int) -> void: _s.partner_lines = i; _save(), "Fewer: only her dawn and run-end lines.")
	add_choice("Auto-place", PackedStringArray(["On", "Off"]), 0 if _s.auto_place else 1,
		func(i: int) -> void: _s.auto_place = i == 0; _save(), "Bought units go on the board if there is room. Starts with the next night.")
	add_choice("Her advice", PackedStringArray(["Runs 1-5", "Always", "Off"]), _s.advice,
		func(i: int) -> void: _s.advice = i; _save(), "After a lost fight, your partner says one tip.")
	add_choice("Confirm selling 2★+", PackedStringArray(["Off", "On"]), 1 if _s.confirm_sell_2star else 0,
		func(i: int) -> void: _s.confirm_sell_2star = i == 1; _save(), "Selling a 2★ or 3★ unit asks once more.")
	add_choice("Cursor repeat", PackedStringArray(["Slow", "Normal", "Fast"]), _s.cursor_repeat,
		func(i: int) -> void: _s.cursor_repeat = i; _save(), "How fast the cursor moves when you hold a direction.")
	add_choice("Good pick glow", PackedStringArray(["On", "Off"]), 0 if _s.good_pick_glow else 1,
		func(i: int) -> void: _s.good_pick_glow = i == 0; _save(), "Shop units that fit your board glow.")
	add_button("Controls", _open_controls, "Move any button, on keyboard and on controller.")
	var dz: PackedStringArray = PackedStringArray()
	for v: int in Settings.DEADZONES:
		dz.append("%d%%" % v)
	add_choice("Stick deadzone", dz, maxi(0, Settings.DEADZONES.find(_s.deadzone)),
		func(i: int) -> void: _s.deadzone = Settings.DEADZONES[i]; _s.apply_controls(); _save(), "How far the stick must move before the cursor moves.")
	add_choice("Window", PackedStringArray(Settings.WINDOW_MODES), _s.window_mode,
		func(i: int) -> void: _s.window_mode = i; _s.apply_video(); _save())
	add_choice("VSync", PackedStringArray(["On", "Off"]), 0 if _s.vsync else 1,
		func(i: int) -> void: _s.vsync = i == 0; _s.apply_video(); _save(), "On stops screen tearing.")
	var caps: PackedStringArray = PackedStringArray()
	for c: int in Settings.FPS_CAPS:
		caps.append("%d" % c if c > 0 else "No cap")
	add_choice("FPS cap", caps, _s.fps_cap,
		func(i: int) -> void: _s.fps_cap = i; _s.apply_video(); _save(), "Frames per second. A lower cap saves battery.")
	if ContentPack.installed():
		add_choice("Adult content", PackedStringArray(["Off", "On: I am 18 or older"]), 1 if _s.adult_content else 0,
			func(i: int) -> void: _s.adult_content = i == 1; _s.adult_confirmed = _s.adult_confirmed or i == 1; _save(),
			"Off shows the safe version of every scene and Gallery entry. Turning it on confirms you are 18 or older.")
	add_choice("Reduced motion", PackedStringArray(["Off", "On"]), 1 if _s.reduced_motion else 0,
		func(i: int) -> void: _s.reduced_motion = i == 1; _save(), "No cut-in, no moving paintings.")
	add_choice("Skip scenes", PackedStringArray(["Off", "On"]), 1 if _s.skip_scenes else 0,
		func(i: int) -> void: _s.skip_scenes = i == 1; _save(), "Chats and scenes don't play by themselves. They wait in the Gallery.")
	add_choice("Gallery on the title menu", PackedStringArray(["Show", "Hide"]), 1 if _s.hide_gallery else 0,
		func(i: int) -> void: _s.hide_gallery = i == 1; _save(), "Takes effect the next time the title menu opens.")
	add_button("Show tips again", _reset_tips, "Every tip shows again the next time its thing comes up.")
	add_button("Back", func() -> void: visible = false; closed.emit())
	super._ready()
	_controls = ControlsMenu.new()
	add_child(_controls)
	_controls.visible = false
	_controls.closed.connect(func() -> void:
		_panel.visible = true
		_dim.visible = true
		redraw())


func _unhandled_input(event: InputEvent) -> void:
	if _controls != null and _controls.visible:
		return
	super._unhandled_input(event)


func _open_controls() -> void:
	_panel.visible = false
	_dim.visible = false
	_controls.row = 0
	_controls.visible = true
	_controls.redraw()


func _reset_tips() -> void:
	var p: Profile = RunFlow.profile
	if p == null:
		p = Profile.load_or_new(RunFlow.profile_path) if RunFlow.saving else Profile.new()
	p.tips_seen.clear()
	if RunFlow.saving:
		p.save(RunFlow.profile_path)
	rows[row].help = "Done. Tips will show again."


func _save() -> void:
	_s.save_file()
	_s.apply_audio()
	changed_look.emit()
