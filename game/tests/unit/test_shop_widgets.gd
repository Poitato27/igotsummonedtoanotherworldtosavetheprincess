extends GutTest
## The night screen's shop widgets: shop cards (face, cost frame, copies, combine glow), the padlock
## button, the odds row, button prompts, heraldic charges, the unit sheet's shop preview and tally tabs,
## the traits scroll on a pad, plus the words in the trait and enemy data.

const HARD_NAMES: Array[String] = ["Hexblade", "Archon", "Juggernaut", "Bushwhacker", "Boulderer", "Reaver", "Marauder", "Skulker", "Hexer", "Cutpurse", "Rockthrower"]


func before_each() -> void:
	Game.run = null
	Game.night = null
	ButtonPrompt.pad_last = false


func after_all() -> void:
	Game.run = null
	Game.night = null
	ButtonPrompt.pad_last = false


func _run_with_night(seed_value: int = 7) -> NightState:
	Game.run = RunState.new(Game.content, seed_value, &"isolde")
	Game.run.skip_first_night()
	Game.run.gold = 60
	Game.night = Game.run.start_night()
	return Game.night


func _rc() -> RunContent:
	return Game.run.rc if Game.run != null else RunState.new(Game.content, 1, &"isolde").rc


# ---------------------------------------------------------------- heraldry

func test_every_trait_has_its_own_charge() -> void:
	var seen: Dictionary = {}
	for t: TraitData in Game.content.traits:
		var ch: StringName = Heraldry.for_id(t.id)
		assert_true(Heraldry.has(ch), "%s has a charge" % t.id)
		assert_false(seen.has(ch), "%s's charge is not shared with another trait" % t.id)
		seen[ch] = true


func test_enemy_types_and_modifiers_have_pictures_not_letters() -> void:
	var rc: RunContent = _rc()
	var used: Dictionary = {}
	for t: TraitData in Game.content.traits:
		used[Heraldry.for_id(t.id)] = String(t.id)
	for m: NightModifierData in rc.modifiers:
		var ch: StringName = Heraldry.for_id(m.id)
		assert_true(Heraldry.has(ch), "modifier %s has a picture" % m.id)
		assert_false(used.has(ch), "modifier %s's picture is its own" % m.id)
		used[ch] = String(m.id)
	for et: EnemyTypeData in rc.enemy_types:
		assert_true(Heraldry.has(Heraldry.for_id(et.id)), "enemy type %s has a picture" % et.id)


func test_badges_and_chips_draw_every_charge() -> void:
	var host := Control.new()
	add_child_autofree(host)
	for ch: StringName in Heraldry.CHARGES:
		var chip := RoundChip.new()
		chip.charge = ch
		chip.caption = String(ch)
		host.add_child(chip)
	var badge := TraitBadge.make(Game.content.traits[0])
	host.add_child(badge)
	assert_eq(badge.charge, Heraldry.for_id(Game.content.traits[0].id))
	await wait_process_frames(2)
	assert_eq(host.get_child_count(), Heraldry.CHARGES.size() + 1)


# ---------------------------------------------------------------- shop card

func test_every_unit_has_a_face_for_the_shop() -> void:
	for u: UnitData in Game.content.units:
		var f: Array = Portrait.face_for(u)
		assert_not_null(f[0], "%s has a picture for the shop card" % u.id)


func test_cost_colors_are_five_different_colors() -> void:
	var seen: Dictionary = {}
	for c: int in range(1, 6):
		seen[ShopCard.cost_color(c).to_html()] = true
	assert_eq(seen.size(), 5)


func test_shop_card_counts_copies_and_glows_on_the_third() -> void:
	var ns: NightState = _run_with_night()
	var d: UnitData = ns.shop[0]
	assert_eq(ShopCard.copies_owned(ns.run, d), 0)
	ns.run.bench[0] = OwnedUnit.new(d, 1, d.cost)
	assert_eq(ShopCard.copies_owned(ns.run, d), 1)
	ns.run.bench[1] = OwnedUnit.new(d, 1, d.cost)
	var card := ShopCard.new()
	add_child_autofree(card)
	card.unit = d
	card.owned = ShopCard.copies_owned(ns.run, d)
	assert_eq(card.owned, 2)
	assert_true(card.combines(), "the third copy combines")
	assert_true(card.is_processing(), "the glow animates")
	assert_string_contains(card._get_tooltip(Vector2.ZERO), "2-star")
	card.owned = 0
	assert_false(card.combines())
	await wait_process_frames(1)


# ---------------------------------------------------------------- lock, odds, prompts

func test_lock_button_shows_open_and_locked() -> void:
	var b := LockButton.new()
	add_child_autofree(b)
	assert_true(b.toggle_mode)
	assert_eq(b.label(), "Lock")
	assert_string_contains(b._get_tooltip(Vector2.ZERO), "Lock the shop")
	b.set_pressed_no_signal(true)
	assert_eq(b.label(), "Locked")
	assert_string_contains(b._get_tooltip(Vector2.ZERO), "locked")
	assert_eq(b.find_children("*", "ButtonPrompt", true, false).size(), 1, "it shows its own button prompt")


func test_odds_row_says_the_tier_and_what_the_next_one_opens() -> void:
	var o := OddsRow.new()
	add_child_autofree(o)
	o.set_odds(ShopPool.odds(1), 1)
	var t: String = o._get_tooltip(Vector2.ZERO)
	assert_string_contains(t, "up to 2 gold")
	assert_string_contains(t, "70% chance to cost 1 gold")
	assert_string_contains(t, "3-gold units")
	o.set_odds(ShopPool.odds(4), 4)
	assert_false(o._get_tooltip(Vector2.ZERO).contains("Upgrade Keep"), "no next tier at 4")


func test_keys_match_the_gdd() -> void:
	var want := {&"reroll": "R", &"lock_shop": "E", &"sell_unit": "S", &"start_fight": "Space", &"buy_1": "1", &"buy_5": "5", &"traits_panel": "T"}
	for a: StringName in want:
		var p := ButtonPrompt.make(a)
		autofree(p)
		assert_eq(p.glyph(), ["key", want[a]], "key for %s" % a)


func test_prompts_switch_to_the_pad_buttons() -> void:
	var p := ButtonPrompt.make(&"reroll")
	add_child_autofree(p)
	ButtonPrompt.pad_last = true
	var g: Array = p.glyph()
	assert_eq(g[0], "face")
	assert_eq(g[1], "X")
	assert_eq(ButtonPrompt.make(&"lock_shop").glyph()[1], "Y")
	assert_eq(ButtonPrompt.make(&"start_fight").glyph(), ["pill", "RT"])
	assert_eq(ButtonPrompt.make(&"tab_prev").glyph(), ["pill", "LT"])
	assert_eq(ButtonPrompt.make(&"traits_panel").glyph(), ["pill", "View"])
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	ButtonPrompt.pad_last = false
	p._input(pad)
	assert_true(ButtonPrompt.pad_last, "a pad press switches the prompts")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_R
	key.pressed = true
	p._input(key)
	assert_false(ButtonPrompt.pad_last, "a key press switches back")


# ---------------------------------------------------------------- unit sheet

func _texts(n: Node) -> String:
	var out: PackedStringArray = []
	for c: Node in n.find_children("*", "", true, false):
		if c is Label:
			out.append((c as Label).text)
		elif c is RichTextLabel:
			out.append((c as RichTextLabel).get_parsed_text())
	return "\n".join(out)


func test_shop_hover_shows_traits_now_and_after_and_the_star_line() -> void:
	var ns: NightState = _run_with_night()
	var d: UnitData = null
	for u: UnitData in ns.shop:
		if u != null and not ns.run.board.values().any(func(o: OwnedUnit) -> bool: return o.data.id == u.id):
			d = u
			break
	assert_not_null(d, "a shop unit that isn't on the board")
	ns.run.bench[0] = OwnedUnit.new(d, 1, d.cost)
	ns.run.bench[1] = OwnedUnit.new(d, 1, d.cost)
	var sheet := UnitSheet.new()
	sheet.config = Game.content.config
	add_child_autofree(sheet)
	await wait_process_frames(1)
	sheet.show_shop_unit(d, ns)
	var all: String = _texts(sheet)
	assert_string_contains(all, "If you buy %s and put %s on the board" % [d.object_pronoun(), d.object_pronoun()])
	assert_string_contains(all, "→")
	assert_string_contains(all, "Buying this %s makes a 2-star %s." % [d.short_name, d.short_name])


func test_sheet_on_an_owned_unit_says_how_many_more_for_a_star() -> void:
	var ns: NightState = _run_with_night()
	assert_true(ns.buy(0), "buy one unit")
	var o: OwnedUnit = null
	for h: int in ns.run.board:
		o = ns.run.board[h]
		break
	assert_not_null(o)
	var sheet := UnitSheet.new()
	sheet.config = Game.content.config
	add_child_autofree(sheet)
	await wait_process_frames(1)
	sheet.show_unit(o, ns.active_traits())
	var have: int = ns.run._copies(o.data, o.star).size()
	assert_string_contains(_texts(sheet), "Get %d more %s to make a %d-star %s." % [3 - have, o.data.short_name, o.star + 1, o.data.short_name])
	assert_string_contains(_texts(sheet), "Traits on your board")
	assert_false(_texts(sheet).contains("Her traits"), "no 'her' for every unit")


func test_tally_tabs_cycle_with_the_shoulder_keys() -> void:
	var ns: NightState = _run_with_night()
	var sim := CombatSim.new(ns.start_fight())
	var sheet := UnitSheet.new()
	sheet.config = Game.content.config
	add_child_autofree(sheet)
	await wait_process_frames(1)
	sheet.show_tally(sim)
	assert_eq(sheet.tally_mode, UnitSheet.TallyMode.DEALT)
	var ev := InputEventAction.new()
	ev.action = &"tab_next"
	ev.pressed = true
	sheet._unhandled_input(ev)
	assert_eq(sheet.tally_mode, UnitSheet.TallyMode.TAKEN)
	sheet.cycle_tab(-1)
	sheet.cycle_tab(-1)
	assert_eq(sheet.tally_mode, UnitSheet.TallyMode.HEALED, "wraps around")
	assert_eq(sheet.find_children("*", "ButtonPrompt", true, false).size(), 2, "LT and RT prompts by the tabs")


func test_stat_discs_explain_themselves() -> void:
	assert_eq(StatDisc.new("1", "Range").tooltip_text, "Range 1: hits enemies right next to this unit.")
	assert_string_contains(StatDisc.new("4", "Range").tooltip_text, "up to 4 hexes")
	assert_string_contains(StatDisc.new("800", "Health").tooltip_text, "damage this unit can take")


# ---------------------------------------------------------------- traits scroll

func test_traits_scroll_takes_the_pad_and_unfolds_the_picked_row() -> void:
	var list: Array[Dictionary] = []
	for t: TraitData in Game.content.traits:
		list.append({"trait": t, "count": t.tiers[0], "tier": 0})
	var host := Control.new()
	host.size = Vector2(1600, 900)
	add_child_autofree(host)
	var scroll := TraitsScroll.new()
	scroll.position = Vector2(26, 140)
	scroll.size = Vector2(300, 440)
	host.add_child(scroll)
	scroll.set_traits(list)
	assert_eq(scroll.focus_mode, Control.FOCUS_ALL)
	assert_true((scroll.get("_caption") as Label).visible, "the steps are explained")
	scroll.toggle_focus()
	assert_true(scroll.has_focus())
	assert_eq(scroll.selected(), 0)
	scroll.move_selection(1)
	scroll.move_selection(10)
	assert_eq(scroll.selected(), list.size() - 1, "stops at the last row")
	await wait_process_frames(2)
	var rows: VBoxContainer = scroll.get("_rows")
	var last: Control = rows.get_child(list.size() - 1)
	var t: TraitData = list[list.size() - 1]["trait"]
	assert_string_contains(_texts(last), t.text, "the picked row shows its text")
	scroll.toggle_focus()
	assert_false(scroll.has_focus())
	assert_eq(scroll.selected(), -1)


# ---------------------------------------------------------------- night screen

func test_night_screen_uses_the_new_shelf() -> void:
	_run_with_night()
	var scene: Node = (load("res://scenes/night.tscn") as PackedScene).instantiate()
	add_child_autofree(scene)
	await wait_process_frames(2)
	assert_true(scene.get("_lock") is LockButton, "the padlock button")
	assert_not_null(scene.get("_odds"), "the odds row")
	var gold: int = Game.run.gold
	var ev := InputEventAction.new()
	ev.action = &"buy_1"
	ev.pressed = true
	scene.call("_unhandled_input", ev)
	assert_lt(Game.run.gold, gold, "key 1 buys the first card")


# ---------------------------------------------------------------- words

func test_trait_texts_name_each_step() -> void:
	for t: TraitData in Game.content.traits:
		for step: int in t.tiers:
			assert_string_contains(t.text, "At %d:" % step, "%s says what step %d does" % [t.id, step])
		assert_false(t.text.contains(" / "), "%s has no slash lists" % t.id)
		assert_false(t.text.contains(" s."), "%s writes seconds in full" % t.id)


func test_enemy_names_are_plain_words() -> void:
	for et: EnemyTypeData in _rc().enemy_types:
		for n: String in et.melee_names + et.ranged_names:
			assert_false(HARD_NAMES.has(n), "%s: %s is a hard word" % [et.id, n])
		assert_false(et.rule_text.contains(" s.") or et.rule_text.contains(" s,"), "%s writes seconds in full" % et.id)


func test_male_units_say_him() -> void:
	for id: StringName in [&"roland", &"tobin", &"dario"]:
		assert_eq(Game.content.unit_by_id(id).object_pronoun(), "him", String(id))
	assert_eq(Game.content.unit_by_id(&"kes").object_pronoun(), "her")


# ---------------------------------------------------------------- r3board: traits scroll bottom line

func test_traits_scroll_read_all_line_is_not_cut_off() -> void:
	# The night 4 board of the review (11_night4_f1_prep): three traits on, three off, the Deck's height.
	var c: ContentSet = Game.content
	var counts: Dictionary = {&"cleric": 4, &"royal_guard": 4, &"knight": 2, &"archer": 1, &"elven": 1, &"mage": 1}
	for h: float in [1000.0, 900.0]:
		var list: Array[Dictionary] = []
		for id: StringName in counts:
			var t: TraitData = c.trait_by_id(id)
			list.append({"trait": t, "count": counts[id], "tier": t.tier_for(counts[id])})
		var host := Control.new()
		host.size = Vector2(1600, h)
		add_child_autofree(host)
		var scroll := TraitsScroll.new()
		scroll.position = Vector2(26, 140)
		scroll.size = Vector2(300, 440)
		host.add_child(scroll)
		scroll.set_traits(list)
		await wait_process_frames(3)
		var more: Label = scroll.get("_more")
		var bottom: float = scroll.get_global_rect().end.y - 26.0   # the bottom rod
		var rows: VBoxContainer = scroll.get("_rows")
		for r: Node in rows.get_children():
			assert_lt((r as Control).get_global_rect().end.y, bottom + 0.5, "row ends above the bottom rod (%d high)" % h)
		if more.visible:
			assert_lt(more.get_global_rect().end.y, bottom + 0.5, "the read-all line ends above the bottom rod (%d high)" % h)
		host.queue_free()


# ---------------------------------------------------------------- r3board: top bar chips and pips

func test_chips_shrink_to_stay_clear_of_the_seal() -> void:
	var host := Control.new()
	host.size = Vector2(1600, 1000)
	add_child_autofree(host)
	var row := HBoxContainer.new()
	row.position = Vector2(900, 4)
	host.add_child(row)
	for n: String in ["Ambushers", "Siege ladders", "Holy night"]:
		var c := RoundChip.new()
		c.caption = n
		c.radius = 26.0
		row.add_child(c)
	var wide: float = row.get_combined_minimum_size().x
	var limit: float = 900.0 + wide - 40.0
	RoundChip.keep_left_of(row, func() -> float: return limit)
	await wait_process_frames(3)
	var chip: RoundChip = row.get_child(1)
	assert_true(chip.compact, "chips go compact when the row reaches the seal")
	assert_eq(chip.caption_lines(), PackedStringArray(["Siege", "ladders"]), "two words on two lines")
	assert_lt(row.global_position.x + row.get_combined_minimum_size().x, limit + 0.5, "and the row ends left of it")
	# A short row stays as it is.
	var row2 := HBoxContainer.new()
	row2.position = Vector2(100, 4)
	host.add_child(row2)
	var c2 := RoundChip.new()
	c2.caption = "Rain"
	row2.add_child(c2)
	RoundChip.keep_left_of(row2, func() -> float: return 1300.0)
	await wait_process_frames(2)
	assert_false(c2.compact)


func test_pad_reads_the_fight_pips_from_the_traits_scroll() -> void:
	var host := Control.new()
	host.size = Vector2(1600, 900)
	add_child_autofree(host)
	var banner := NightBanner.new()
	banner.pips = [NightBanner.Pip.DONE, NightBanner.Pip.NOW, NightBanner.Pip.FUTURE, NightBanner.Pip.ELITE] as Array[NightBanner.Pip]
	banner.pip_tips = PackedStringArray(["Fight 1 (done): 4 enemies.", "Fight 2: 5 enemies.", "Fight 3: 5 enemies.", "Fight 4: 6 enemies, 1 elite."])
	host.add_child(banner)
	assert_eq(banner.focus_mode, Control.FOCUS_NONE, "the banner takes no clicks or keys by itself")
	var scroll := TraitsScroll.new()
	scroll.position = Vector2(26, 140)
	scroll.size = Vector2(300, 440)
	host.add_child(scroll)
	var t: TraitData = Game.content.traits[0]
	scroll.set_traits([{"trait": t, "count": t.tiers[0], "tier": 0}] as Array[Dictionary])
	scroll.toggle_focus()
	assert_eq(scroll.selected(), 0)
	var up := InputEventAction.new()
	up.action = &"ui_up"
	up.pressed = true
	scroll._gui_input(up)
	assert_true(banner.has_focus(), "up from the top row goes to the fight pips")
	assert_eq(banner.pad_pip(), 1, "on this fight's pip")
	var right := InputEventAction.new()
	right.action = &"ui_right"
	right.pressed = true
	banner._gui_input(right)
	banner._gui_input(right)
	banner._gui_input(right)
	assert_eq(banner.pad_pip(), 3, "right moves on, and stops at the elite")
	var down := InputEventAction.new()
	down.action = &"ui_down"
	down.pressed = true
	banner._gui_input(down)
	assert_true(scroll.has_focus(), "down gives the cursor back to the scroll")
	assert_eq(banner.pad_pip(), -1)
	assert_eq(banner.focus_mode, Control.FOCUS_NONE)
	assert_eq(scroll.selected(), 0, "on its top row")
