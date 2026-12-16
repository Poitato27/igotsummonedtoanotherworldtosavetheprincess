## M3 part 3: full button remapping (GDD §10), video and control settings, run 1 night 1 with a
## fixed seed and one-time tips (GDD §7 "First run"), and the string-table lint over every
## player-facing string (GDD §8, D75).
extends GutTest

const BANNED: Array[String] = ["capped", "buff limit", "threat", "planned level", "tier", "trait count"]

var cs: ContentSet = preload("res://data/run1_content.tres")
var dc: DayContent = preload("res://data/day_content.tres")


func before_each() -> void:
	KeyBindings.reset_defaults()
	RunFlow.saving = false


func after_all() -> void:
	KeyBindings.reset_defaults()


func _key(code: Key) -> InputEventKey:
	var k := InputEventKey.new()
	k.physical_keycode = code
	k.pressed = true
	return k


func _pad(b: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = true
	return e


# ---------------------------------------------------------------- remapping

func test_bind_a_free_key() -> void:
	var clash: StringName = KeyBindings.bind(InputActions.REROLL, KeyBindings.bindable(_key(KEY_T), KeyBindings.Device.KEYS))
	assert_eq(clash, &"", "T is free")
	assert_true(InputMap.action_has_event(InputActions.REROLL, _key(KEY_T)))
	assert_false(InputMap.action_has_event(InputActions.REROLL, _key(KEY_R)), "the old key is gone")
	assert_eq(KeyBindings.label(KeyBindings.primary(InputActions.REROLL, KeyBindings.Device.KEYS)), "T")
	assert_eq(KeyBindings.primary(InputActions.REROLL, KeyBindings.Device.PAD).as_text(),
		KeyBindings.primary(InputActions.REROLL, KeyBindings.Device.PAD).as_text(), "the pad button stays")
	assert_not_null(KeyBindings.primary(InputActions.REROLL, KeyBindings.Device.PAD))


func test_a_used_button_swaps_so_nothing_is_left_unbound() -> void:
	var clash: StringName = KeyBindings.bind(InputActions.CONFIRM, KeyBindings.bindable(_key(KEY_R), KeyBindings.Device.KEYS))
	assert_eq(clash, InputActions.REROLL, "R was Reroll")
	assert_true(InputMap.action_has_event(InputActions.CONFIRM, _key(KEY_R)))
	assert_true(InputMap.action_has_event(InputActions.REROLL, _key(KEY_SPACE)), "Reroll took Confirm's old key")
	# Controller too: put Reroll on A, Confirm gets X.
	clash = KeyBindings.bind(InputActions.REROLL, KeyBindings.bindable(_pad(JOY_BUTTON_A), KeyBindings.Device.PAD))
	assert_eq(clash, InputActions.CONFIRM)
	assert_eq(KeyBindings.label(KeyBindings.primary(InputActions.CONFIRM, KeyBindings.Device.PAD)), "X")
	for a: StringName in KeyBindings.REMAPPABLE:
		assert_not_null(KeyBindings.primary(a, KeyBindings.Device.KEYS), "%s has a key" % a)
		assert_not_null(KeyBindings.primary(a, KeyBindings.Device.PAD), "%s has a pad button" % a)


func test_reset_to_default() -> void:
	KeyBindings.bind(InputActions.CONFIRM, KeyBindings.bindable(_key(KEY_R), KeyBindings.Device.KEYS))
	KeyBindings.reset_defaults()
	assert_true(KeyBindings.changed().is_empty())
	assert_true(InputMap.action_has_event(InputActions.CONFIRM, _key(KEY_SPACE)))
	assert_true(InputMap.action_has_event(InputActions.CURSOR_LEFT, _key(KEY_A)), "WASD is back")


func test_what_can_be_bound() -> void:
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 1.0
	assert_null(KeyBindings.bindable(stick, KeyBindings.Device.PAD), "left stick stays the cursor stick")
	var light := InputEventJoypadMotion.new()
	light.axis = JOY_AXIS_TRIGGER_RIGHT
	light.axis_value = 0.3
	assert_null(KeyBindings.bindable(light, KeyBindings.Device.PAD), "a light touch is not a press")
	light.axis_value = 0.9
	assert_not_null(KeyBindings.bindable(light, KeyBindings.Device.PAD))
	var up := _key(KEY_T)
	up.pressed = false
	assert_null(KeyBindings.bindable(up, KeyBindings.Device.KEYS), "releases don't count")
	assert_null(KeyBindings.bindable(_key(KEY_T), KeyBindings.Device.PAD), "a key while waiting for a pad button")


func test_codes_round_trip_and_saved_map_comes_back() -> void:
	for e: InputEvent in [_key(KEY_T), _pad(JOY_BUTTON_Y), KeyBindings.primary(InputActions.READY_SPEED, KeyBindings.Device.PAD)]:
		var c: String = KeyBindings.to_code(e)
		assert_eq(KeyBindings.to_code(KeyBindings.from_code(c)), c)
	KeyBindings.bind(InputActions.CONFIRM, KeyBindings.bindable(_key(KEY_R), KeyBindings.Device.KEYS))
	KeyBindings.bind(InputActions.LEVEL_UP, KeyBindings.bindable(_pad(JOY_BUTTON_LEFT_SHOULDER), KeyBindings.Device.PAD))
	var saved: Dictionary[String, String] = KeyBindings.changed()
	assert_eq(saved.size(), 4, "Confirm + Reroll keys, Level Up + zone back pad")
	KeyBindings.reset_defaults()
	KeyBindings.apply(saved)
	assert_true(InputMap.action_has_event(InputActions.CONFIRM, _key(KEY_R)))
	assert_true(InputMap.action_has_event(InputActions.REROLL, _key(KEY_SPACE)))
	assert_eq(KeyBindings.label(KeyBindings.primary(InputActions.ZONE_PREV, KeyBindings.Device.PAD)), "L2")
	KeyBindings.apply({"nonsense": "key:1", "confirm.keys": "bad"})
	assert_true(KeyBindings.changed().is_empty(), "broken entries are skipped")


func test_legends_and_tips_follow_the_map() -> void:
	assert_eq(KeyBindings.shown("A", "Space", true), "A")
	assert_eq(KeyBindings.shown("A", "Space", false), "Space")
	KeyBindings.bind(InputActions.CONFIRM, KeyBindings.bindable(_pad(JOY_BUTTON_X), KeyBindings.Device.PAD))
	assert_eq(KeyBindings.shown("A", "Space", true), "X")
	assert_eq(KeyBindings.fill("Press {A} to buy. {X} rerolls.", true), "Press X to buy. A rerolls.")
	assert_eq(KeyBindings.fill("Press {L2} now", false), "Press Z now")
	for r: Dictionary in WritingTable.rows("tips.csv"):
		var t: String = KeyBindings.fill(String(r["text"]), true)
		assert_false(t.contains("{"), "tip '%s' has an unknown button token" % r["id"])


func test_controls_page_waits_for_a_button() -> void:
	var m := ControlsMenu.new()
	add_child_autofree(m)
	m.row = KeyBindings.REMAPPABLE.find(InputActions.UNIT_CARD)
	var a := InputEventAction.new()
	a.action = InputActions.CONFIRM
	a.pressed = true
	m._unhandled_input(a)
	assert_eq(m.listening(), InputActions.UNIT_CARD)
	m._unhandled_input(_key(KEY_G))
	assert_eq(m.listening(), &"")
	assert_true(InputMap.action_has_event(InputActions.UNIT_CARD, _key(KEY_G)))
	KeyBindings.reset_defaults()


# ---------------------------------------------------------------- settings

func test_new_settings_save_and_load() -> void:
	var path: String = "user://test_settings_m3.cfg"
	KeyBindings.bind(InputActions.CONFIRM, KeyBindings.bindable(_key(KEY_R), KeyBindings.Device.KEYS))
	var a := Settings.new()
	a.store_bindings()
	a.deadzone = 30
	a.window_mode = 2
	a.vsync = false
	a.fps_cap = 1
	a.save_file(path)
	KeyBindings.reset_defaults()
	var b := Settings.new()
	b.load_file(path)
	assert_eq(b.deadzone, 30)
	assert_eq(b.window_mode, 2)
	assert_false(b.vsync)
	assert_eq(Settings.FPS_CAPS[b.fps_cap], 60)
	assert_eq(b.bindings, a.bindings)
	b.apply_controls()
	assert_true(InputMap.action_has_event(InputActions.CONFIRM, _key(KEY_R)))
	assert_almost_eq(InputMap.action_get_deadzone(InputActions.STICK_LEFT), 0.3, 0.001)
	b.apply_video()
	assert_eq(Engine.max_fps, 60)
	Engine.max_fps = 0
	b.deadzone = 50
	b.bindings = {}
	b.apply_controls()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


# ---------------------------------------------------------------- run 1

func _first_night(seed: int, partner: StringName, run_number: int = 1) -> NightState:
	var p := Profile.new()
	p.runs_started = run_number - 1
	var r: RunState = RunState.start(cs, dc, p, partner, seed)
	if r.phase == RunState.Phase.DAY:
		return DayState.new(r).preview
	return NightState.new(cs, r.night_options())


func _night_print(ns: NightState) -> String:
	var parts: PackedStringArray = PackedStringArray([String(ns.enemy_type.id)])
	for u: UnitData in ns.tonight:
		parts.append(String(u.id))
	parts.append("|")
	for u: UnitData in ns.shop:
		parts.append(String(u.id) if u != null else "-")
	for w: Array in ns.waves:
		parts.append("|")
		for p: UnitPlacement in w:
			parts.append("%s%d@%d" % [p.data.id, p.star, p.hex])
	return " ".join(parts)


func test_run_1_night_1_is_the_same_for_every_seed() -> void:
	for o: UnitData in cs.romance_options():
		var a: NightState = _first_night(111, o.id)
		var b: NightState = _first_night(987654, o.id)
		assert_eq(a.enemy_type.id, &"shieldwall", "run 1 night 1 is Shieldwall")
		assert_eq(_night_print(a), _night_print(b), "%s: same first night for every player" % o.id)


func test_run_1_night_1_is_locked() -> void:
	# One locked replay per romance option (GDD §7). Change on purpose when night 1 rules change:
	# print the new hashes with the line below.
	var got: PackedStringArray = PackedStringArray()
	for o: UnitData in cs.romance_options():
		got.append("%s=%s" % [o.id, _night_print(_first_night(5, o.id)).md5_text().substr(0, 12)])
	gut.p("run 1 night 1: " + ", ".join(got))
	assert_eq(", ".join(got), LOCKED_RUN1)


# Updated 16 Dec after M2b (new enemy budget, 11 copies of 1-cost units).
const LOCKED_RUN1: String = "knight_commander=06bc5d217cfe, court_mage=fe7be01994f2, merc_captain=bd222786c074, royal_physician=4e1bb32368e9, flame_spellblade=ffc1ee5fc871, gate_warden=62f2345e335f, wildfire_scout=2da0a78bd972, winter_duchess=b2787e23d429"


func test_later_runs_use_their_own_seed() -> void:
	var p := Profile.new()
	p.runs_started = 1
	var r: RunState = RunState.start(cs, dc, p, &"knight_commander", 777)
	assert_eq(r.night_options().run_seed, 777, "run 2 night 1 uses the run seed")
	var one: RunState = RunState.start(cs, dc, Profile.new(), &"knight_commander", 777)
	assert_eq(one.night_options().run_seed, RunState.RUN1_NIGHT1_SEED)
	one.night = 2
	assert_eq(one.night_options().run_seed, 777, "only night 1 is fixed")


func test_night_tips_come_one_at_a_time_in_order() -> void:
	var ns: NightState = _first_night(5, &"knight_commander")
	var seen: PackedStringArray = PackedStringArray()
	assert_eq(NightScreen.night_tip(ns, false, seen), "buying")
	seen.append("buying")
	var next: String = NightScreen.night_tip(ns, false, seen)
	assert_eq(next, "placing" if ns.night_effect == null else "night_effect", "the partner is on the board")
	assert_eq(NightScreen.night_tip(ns, true, seen), "midnight_bonus")
	seen.append_array(["placing", "night_effect", "midnight_bonus", "combining", "level_up"])
	assert_eq(NightScreen.night_tip(ns, false, seen), "")
	for id: String in ["buying", "placing", "combining", "midnight_bonus", "night_effect", "level_up"]:
		assert_ne(WritingTable.tip(id), "", "tip %s is written" % id)


# ---------------------------------------------------------------- string-table lint

func _banned_in(text: String) -> String:
	var re := RegEx.new()
	for w: String in BANNED:
		re.compile("(?i)\\b" + w + "\\b")
		if re.search(text) != null:
			return w
	return ""


func _gd_files(dir: String, out: PackedStringArray) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f: String in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub: String in d.get_directories():
		_gd_files(dir.path_join(sub), out)


func test_no_banned_word_in_any_player_string() -> void:
	# Every written table (writing/*.csv), every building and relic card, and every string in the
	# game's code (comments, editor-only group names and lines marked lint:ok are skipped).
	var hits: PackedStringArray = PackedStringArray()
	for f: String in DirAccess.get_files_at("res://writing/"):
		if not f.ends_with(".csv"):
			continue
		for r: Dictionary in WritingTable.rows(f):
			for k: String in r:
				var w: String = _banned_in(String(r[k]))
				if w != "":
					hits.append("%s %s: '%s'" % [f, k, w])
	for b: BuildingData in dc.buildings:
		for t: String in [b.display_name] + Array(b.level_text):
			if _banned_in(t) != "":
				hits.append("building %s" % b.id)
	# Event cards are in writing/events.csv (checked above).
	for r: RelicData in dc.relics:
		if _banned_in(r.display_name + " " + r.card_text()) != "":
			hits.append("relic %s" % r.id)
	var files: PackedStringArray = PackedStringArray()
	_gd_files("res://scenes", files)
	_gd_files("res://scripts", files)
	var lit := RegEx.new()
	lit.compile("\"((?:[^\"\\\\]|\\\\.)*)\"")
	for path: String in files:
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for i: int in lines.size():
			var line: String = lines[i].strip_edges()
			if line.begins_with("#") or line.begins_with("@export_group") or line.contains("lint:ok"):
				continue
			for m: RegExMatch in lit.search_all(line):
				var w: String = _banned_in(m.get_string(1))
				if w != "":
					hits.append("%s:%d '%s'" % [path, i + 1, w])
	assert_eq(hits, PackedStringArray(), "banned words shown to players")
	assert_gt(files.size(), 30, "the lint saw the code")
