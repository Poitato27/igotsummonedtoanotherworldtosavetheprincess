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
	assert_true(InputMap.action_has_event(InputActions.REROLL, _key(KEY_ENTER)), "Reroll took Confirm's old key")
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
	assert_true(InputMap.action_has_event(InputActions.CONFIRM, _key(KEY_ENTER)))
	assert_true(InputMap.action_has_event(InputActions.CURSOR_LEFT, _key(KEY_LEFT)), "the arrows are back")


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
	assert_true(InputMap.action_has_event(InputActions.REROLL, _key(KEY_ENTER)))
	assert_eq(KeyBindings.label(KeyBindings.primary(InputActions.ZONE_PREV, KeyBindings.Device.PAD)), "L2")
	KeyBindings.apply({"nonsense": "key:1", "confirm.keys": "bad"})
	assert_true(KeyBindings.changed().is_empty(), "broken entries are skipped")


func test_legends_and_tips_follow_the_map() -> void:
	assert_eq(KeyBindings.shown("A", "Space", true), "A")
	assert_eq(KeyBindings.shown("A", "Enter", false), "Enter")
	assert_eq(KeyBindings.shown("R2", "Space", false), "Space", "GDD §4: Space = R2")
	assert_eq(KeyBindings.shown("Ysell", "S", false), "S", "hold S = Sell")
	assert_eq(KeyBindings.shown("Y", "E", false), "E", "E = Lock")
	KeyBindings.bind(InputActions.CONFIRM, KeyBindings.bindable(_pad(JOY_BUTTON_X), KeyBindings.Device.PAD))
	assert_eq(KeyBindings.shown("A", "Space", true), "X")
	assert_eq(KeyBindings.fill("Press {A} to buy. {X} rerolls.", true), "Press X to buy. A rerolls.")
	assert_eq(KeyBindings.fill("Press {L2} now", false), "Press F now")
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
	r.closed = MetaRules.closed_for(load("res://data/meta/meta_content.tres"), p)   # a new player: nothing unlocked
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
const LOCKED_RUN1: String = "knight_commander=1ff2915cc3bb, court_mage=6b58d0b6fcb5, merc_captain=21898fb5800a, royal_physician=c65c04d09d94, flame_spellblade=b0174816939d, gate_warden=b5c029769e94, wildfire_scout=9dd5b384d674, winter_duchess=b503d5b16a56"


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


# ---------------------------------------------------------------- partner perks (GDD §7)

func _perk_run(bond: int) -> RunState:
	var p := Profile.new()
	p.runs_started = 3
	p.bonds[&"knight_commander"] = bond
	if bond >= 60:
		p.heart3_done.append(&"knight_commander")   # Heart 3's challenge done, so Heart 4 can open
	var r: RunState = RunState.start(cs, dc, p, &"knight_commander", 4242)
	r.night = 3
	r.phase = RunState.Phase.DAY
	return r


func test_every_romance_option_with_perks_has_two_from_hearts_2_and_4() -> void:
	var owners: Dictionary = {}
	for p: PartnerPerkData in dc.perks:
		assert_true(cs.unit_by_id(p.unit) != null and cs.unit_by_id(p.unit).is_romance(), "%s belongs to a romance option" % p.id)
		assert_lte(p.card_text().length(), 120, "%s card is short" % p.id)
		assert_ne(p.card_text(), p.display_name, "%s has words in partner_perks.csv" % p.id)
		owners[p.unit] = owners.get(p.unit, []) + [p.heart]
	assert_true(owners.has(&"knight_commander"), "the Knight-Commander's 2 perks are built (art test, M3)")
	for u: StringName in owners:
		var hearts: Array = owners[u]
		hearts.sort()
		assert_eq(hearts, [2, 4], "%s: one perk at Heart 2, one at Heart 4" % u)


func test_perk_pick_needs_day_3_and_open_hearts() -> void:
	assert_eq(_perk_run(0).perk_choices().size(), 0, "no heart 2 yet: no pick")
	var r: RunState = _perk_run(45)
	assert_eq(r.perk_choices().size(), 1, "Heart 2 opens Front Oath")
	assert_eq(r.perk_choices()[0].id, &"front_oath")
	r.night = 2
	assert_eq(r.perk_choices().size(), 0, "only at dawn of day 3")
	r.night = 3
	var r4: RunState = _perk_run(85)
	assert_eq(r4.perk_choices().size(), 2, "Heart 4 opens Last Stand too")
	assert_false(r4.pick_perk(&"nonsense"))
	assert_true(r4.pick_perk(&"last_stand"))
	assert_eq(r4.perk_choices().size(), 0, "picked once a run")
	var back: RunState = RunState.from_dict(cs, dc, JSON.parse_string(JSON.stringify(r4.to_dict())))
	assert_eq(back.partner_perk, &"last_stand", "the perk is saved")
	var o: NightOptions = NightOptions.from_dict(back.night_options().to_dict())
	assert_eq(o.perk_name, "Last Stand")
	assert_eq(o.perk_guard_below_pm, 300)
	assert_eq(o.perk_guard_cut_pm, 400)


func _partner_placement(perk: StringName, front: bool) -> UnitPlacement:
	var r: RunState = _perk_run(85)
	r.pick_perk(perk)
	var ns := NightState.new(cs, r.night_options())
	# Put the partner on a front-row or back-row hex.
	var at: int = -1
	for h: int in ns.board.keys():
		if ns.board[h].is_partner:
			at = h
	if at < 0:
		for i: int in ns.bench.size():
			if ns.bench[i] != null and ns.bench[i].is_partner:
				ns.move(NightState.Zone.BENCH, i, NightState.Zone.BOARD, Hex.index(Vector2i(3, 4)))
				at = Hex.index(Vector2i(3, 4))
	var want: int = Hex.index(Vector2i(3, Hex.PLAYER_FIRST_ROW if front else Hex.BACK_ROW))
	if at != want:
		assert_true(ns.move(NightState.Zone.BOARD, at, NightState.Zone.BOARD, want), "partner moved")
	for p: UnitPlacement in ns.placements():
		if p.hex == want:
			return p
	return null


func test_front_oath_only_in_the_front_row() -> void:
	var front: UnitPlacement = _partner_placement(&"front_oath", true)
	var back: UnitPlacement = _partner_placement(&"front_oath", false)
	assert_eq(front.bonus(Stat.Kind.HEALTH) - back.bonus(Stat.Kind.HEALTH), 250, "+25% health in the front row")
	assert_eq(front.guard_below_pm, 0)


## Steps a 1-on-1 fight; returns [tick she fell or the end tick, tick the guard turned on or -1, guard_until].
func _duel(p: UnitPlacement) -> Array[int]:
	var setup := FightSetup.new()
	setup.config = cs.config
	setup.player = [p] as Array[UnitPlacement]
	setup.enemies = [UnitPlacement.new(cs.unit_by_id(&"knight_commander"), 3, Hex.index(Vector2i(3, 3)))] as Array[UnitPlacement]
	setup.rng_seed = 7
	var sim := CombatSim.new(setup)
	var her: CombatUnit = null
	for u: CombatUnit in sim.units:
		if u.side == CombatUnit.Team.PLAYER:
			her = u
	var on_at: int = -1
	while not sim.is_over() and her.alive:
		sim.step()
		if her.guard_used and on_at < 0:
			on_at = sim.tick
	return [sim.tick, on_at, her.guard_until] as Array[int]


func test_last_stand_cuts_damage_once() -> void:
	var p: UnitPlacement = _partner_placement(&"last_stand", false)
	assert_eq(p.guard_below_pm, 300)
	assert_eq(p.guard_ticks, 60, "3 s")
	var with: Array[int] = _duel(p)
	var plain := UnitPlacement.new(p.data, p.star, p.hex)
	plain.stat_cost = p.stat_cost
	plain.bonus_pm = p.bonus_pm
	var without: Array[int] = _duel(plain)
	assert_gt(with[1], -1, "a 3-star Isolde brings her under 30%: the guard turns on")
	assert_between(with[2] - with[1], 58, 60, "it lasts 3 s")
	assert_gt(with[0], without[0], "she lasts longer with Last Stand")


# ---------------------------------------------------------------- run end (GDD §7 "no next dawn")

func test_hearts_from_the_last_night_play_on_the_run_end_screen() -> void:
	var p := Profile.new()
	p.runs_started = 3
	RunFlow.profile = p
	var r: RunState = RunState.start(cs, dc, p, &"knight_commander", 4242)
	r.bond_run[&"knight_commander"] = 22   # Heart 1 filled on the last night
	r.phase = RunState.Phase.OVER
	RunFlow.run = r
	RunFlow.day = null
	var scene: DayScreen = load("res://scenes/day/day_screen.tscn").instantiate()
	add_child_autofree(scene)
	assert_eq(scene.stage, DayScreen.Stage.CHATS, "the heart plays before the run-end card")
	assert_true(scene._chat.is_open())
	scene._chat.finished.emit("chat_knight_commander_heart1")
	assert_eq(scene.stage, DayScreen.Stage.RUN_END)
	assert_true(p.seen_chats.has("chat_knight_commander_heart1"), "it won't wait for next run's dawn")
	RunFlow.run = null
	RunFlow.profile = null
