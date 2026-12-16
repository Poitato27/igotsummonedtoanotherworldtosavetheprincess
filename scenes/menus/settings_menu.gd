## Settings v1 (GDD §10, M2a): volume, fight speed, prep timer, UI scale, text size (text size x UI
## scale max 175%: the other sizes show greyed), hold-or-tap, auto-pause, button legend, plus the
## gameplay toggles the night already uses. Every change is saved at once to user://settings.cfg.
class_name SettingsMenu
extends MenuList

signal changed_look

var _s: Settings
var _text_row: Row


func _ready() -> void:
	_s = Settings.current()
	title = "SETTINGS"
	footer = "◀ ▶ change · B back · saved at once"
	var pct: PackedStringArray = PackedStringArray()
	for v: int in range(0, 101, 10):
		pct.append("%d" % v)
	for bus: String in Settings.BUSES:
		var b: String = bus
		add_choice("%s volume" % ("Sound effects" if b == "SFX" else b), pct, floori(_s.volume[b] / 10.0),
			func(i: int) -> void: _s.volume[b] = i * 10; _save(); Audio.preview(b), "0-100. Voice is for your partner's lines.")
	add_choice("Fight speed", PackedStringArray(["x1", "x2"]), _s.fight_speed - 1,
		func(i: int) -> void: _s.fight_speed = i + 1; _save(), "Speed at the start of each fight. R2 still switches it.")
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
		func(i: int) -> void: _s.press_twice = i == 1; _save(), "Press twice: Y twice within 0.5 s sells, R2 twice is Ready.")
	add_choice("Auto-pause", PackedStringArray(["On", "Off"]), 0 if _s.auto_pause else 1,
		func(i: int) -> void: _s.auto_pause = i == 0; _save(), "Pause when the window loses focus or the controller drops.")
	add_choice("Button legend", PackedStringArray(["On", "Off"]), 0 if _s.button_legend else 1,
		func(i: int) -> void: _s.button_legend = i == 0; _save(), "Shows the buttons that work right now.")
	add_choice("Fight result", PackedStringArray(["Moves on after 2 s", "Wait for A"]), 0 if _s.result_auto else 1,
		func(i: int) -> void: _s.result_auto = i == 0; _save())
	add_choice("Auto-place", PackedStringArray(["On", "Off"]), 0 if _s.auto_place else 1,
		func(i: int) -> void: _s.auto_place = i == 0; _save(), "Bought units go on the board if there is room. Starts with the next night.")
	add_choice("Good pick glow", PackedStringArray(["On", "Off"]), 0 if _s.good_pick_glow else 1,
		func(i: int) -> void: _s.good_pick_glow = i == 0; _save(), "Shop units that fit your board glow.")
	add_button("Back", func() -> void: visible = false; closed.emit())
	super._ready()


func _save() -> void:
	_s.save_file()
	_s.apply_audio()
	changed_look.emit()
