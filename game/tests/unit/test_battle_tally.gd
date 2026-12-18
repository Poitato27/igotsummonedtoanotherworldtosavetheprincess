extends GutTest
## The battle tally on the right side: every unit gets a row, heals count, copies can be told apart,
## and each row shows its own value and share of the team's total.


func _sim(player: Array[UnitPlacement], enemies: Array[UnitPlacement], seed: int = 3) -> CombatSim:
	var s: FightSetup = FightKit.setup(player, enemies, seed)
	return CombatSim.new(s)


func _sheet() -> UnitSheet:
	var sheet := UnitSheet.new()
	sheet.config = FightKit.content().config
	sheet.size = Vector2(320, 650)
	add_child_autofree(sheet)
	return sheet


func _rows(sheet: UnitSheet) -> Array[Node]:
	var out: Array[Node] = []
	var box: VBoxContainer = sheet.get("_tally_rows")
	for r: Node in box.get_children():
		if (r as Control).visible:
			out.append(r)
	return out


func test_healing_done_is_counted_without_changing_the_fight() -> void:
	var p: Array[UnitPlacement] = [FightKit.place(&"thalia", 3, 7, 2), FightKit.place(&"isolde", 3, 4, 1), FightKit.place(&"magda", 2, 4, 1)]
	var e: Array[UnitPlacement] = [FightKit.place(&"tobin", 3, 3, 2), FightKit.place(&"sera", 2, 3, 2)]
	var plain := FightKit.setup(p, e, 11)
	plain.record_events = false
	var want: FightResult = CombatSim.new(plain).run()
	var sim := _sim(p, e, 11)
	var got: FightResult = sim.run()
	assert_eq(got.outcome, want.outcome)
	var healed: int = 0
	var heal_events: int = 0
	for i: int in range(0, sim.events.size(), 5):
		if sim.events[i + 1] == CombatSim.Ev.HEAL:
			heal_events += sim.events[i + 3]
	for u: CombatUnit in sim.units:
		healed += u.healing_done
	assert_true(healed > 0, "the cleric healed")
	assert_eq(healed, heal_events, "healing done adds up to the heal events")


func test_tally_shows_every_unit_up_to_nine() -> void:
	var p: Array[UnitPlacement] = []
	var ids: Array[StringName] = [&"isolde", &"maren", &"kes", &"wren", &"greta", &"astrid", &"sera", &"elodie", &"agnes"]
	for i: int in ids.size():
		p.append(FightKit.place(ids[i], i % 7, 4 + i / 7, 1))
	var sim := _sim(p, [FightKit.place(&"tobin", 3, 2, 1)])
	var sheet := _sheet()
	await wait_process_frames(1)
	sheet.show_tally(sim)
	assert_eq(_rows(sheet).size(), 9, "nine rows, nobody dropped")


func test_rows_read_each_units_own_value_and_share() -> void:
	var p: Array[UnitPlacement] = [FightKit.place(&"kes", 2, 6, 1), FightKit.place(&"kes", 4, 6, 1), FightKit.place(&"isolde", 3, 4, 2)]
	var sim := _sim(p, [FightKit.place(&"tobin", 3, 2, 2), FightKit.place(&"sera", 4, 2, 1)])
	sim.run()
	var sheet := _sheet()
	await wait_process_frames(1)
	sheet.show_tally(sim)
	var total: int = 0
	for u: CombatUnit in sim.units:
		if u.side == CombatUnit.Team.PLAYER:
			total += u.damage_dealt
	var rows: Array[Node] = _rows(sheet)
	assert_eq(rows.size(), 3)
	var shares: float = 0.0
	var hints: Array[String] = []
	for r: Node in rows:
		var nm: String = (r.get("nm") as Label).text
		var v: int = int(r.get("value"))
		var match_found: bool = false
		for u: CombatUnit in sim.units:
			if u.side == CombatUnit.Team.PLAYER and u.data.short_name == nm and u.damage_dealt == v:
				match_found = true
		assert_true(match_found, "%s row shows that unit's own damage" % nm)
		shares += float(r.get("share"))
		assert_string_contains((r.get("num") as Label).text, "%")
		hints.append((r.get("hint") as Label).text)
		assert_ne((r.get("stars") as Label).text, "", "stars shown")
	assert_almost_eq(shares, 1.0 if total > 0 else 0.0, 0.01, "shares add up to the whole team")
	assert_eq(hints.count(""), 1, "only the two Kes copies get a place hint")
	assert_true(hints.has("left") and hints.has("right"), "they are told apart: %s" % [hints])


func test_healed_tab_reads_healing_done() -> void:
	var p: Array[UnitPlacement] = [FightKit.place(&"thalia", 3, 7, 2), FightKit.place(&"isolde", 3, 4, 1)]
	var sim := _sim(p, [FightKit.place(&"tobin", 3, 3, 2), FightKit.place(&"sera", 2, 3, 2)], 11)
	sim.run()
	var sheet := _sheet()
	await wait_process_frames(1)
	sheet.tally_mode = UnitSheet.TallyMode.HEALED
	sheet.show_tally(sim)
	var best: Node = _rows(sheet)[0]
	assert_eq((best.get("nm") as Label).text, "Thalia", "the cleric tops the Healed tab")
	assert_true(int(best.get("value")) > 0)


func test_stand_in_units_get_a_face_not_a_letter() -> void:
	var sim := _sim([FightKit.place(&"agnes", 3, 5, 1)], [FightKit.place(&"tobin", 3, 2, 1)])
	var sheet := _sheet()
	await wait_process_frames(1)
	sheet.show_tally(sim)
	var pic: Portrait = _rows(sheet)[0].get("pic")
	assert_not_null(pic.picture, "Agnes shows her face")
