## GDD §6 run-end screen (M5 part 5) and the Heart 3 backup (GDD §7).
extends GutTest

var cs: ContentSet = preload("res://data/run1_content.tres")
var dc: DayContent = preload("res://data/day_content.tres")
var meta: MetaContent = preload("res://data/meta/meta_content.tres")


func before_each() -> void:
	RunFlow.saving = false
	RunFlow.run = null
	RunFlow.day = null
	RunFlow.profile = null


func _run(p: Profile, partner: StringName = &"knight_commander") -> RunState:
	return RunState.start(cs, dc, p, partner, 4242)


## A night where every fight is won with the partner on the board.
func _won_night(r: RunState) -> NightState:
	var ns := NightState.new(cs, r.night_options())
	for f: int in 6:
		var fr := FightResult.new()
		fr.outcome = FightResult.Outcome.WIN
		ns.results.append(fr)
		ns.fight_boards.append(PackedStringArray(["*" + String(r.partner)]))
	return ns


func test_points_row_names_the_next_unlock() -> void:
	var p := Profile.new()
	p.unlock_points = 8
	var r: RunState = _run(p)
	var row: String = DayScreen.points_row(r, 8, [] as Array[StringName], p)
	assert_string_contains(row, "+8 Unlock Points (you have 8)")
	assert_string_contains(row, "Next: Old Comrades, 15 points")
	p.unlock_points = 20
	assert_string_contains(DayScreen.points_row(r, 8, [] as Array[StringName], p), "Can buy: Old Comrades")


func test_more_shows_difficulty_relics_perk_and_gold_log() -> void:
	var p := Profile.new()
	p.runs_started = 3
	p.best_difficulty[&"knight_commander"] = 1
	var r: RunState = _run(p)
	MetaRules.set_difficulty(meta, r, 2, false)
	r.set_starting_perk(meta.starting_perk(&"full_coffers"))
	r.relics.append(&"whetstones")
	r.gold_log.append(["fight", 8, "night 1"])
	r.gold_log.append(["buy", -12, "night 1"])
	r.gold_log.append(["Treasury", -10, "day 2"])
	var t: String = DayScreen.run_end_more_text(r, p)
	assert_string_contains(t, "This run: Level 2")
	assert_string_contains(t, "Best win with Isolde: Level 1")
	assert_string_contains(t, "Starting perk: Full Coffers")
	assert_string_contains(t, "Relics: Whetstones")
	assert_string_contains(t, "Spent at night 12")
	assert_string_contains(t, "Spent in the day 10")
	assert_string_contains(t, "Night 1: fight +8, buy −12  (−4)")
	assert_string_contains(t, "Run Start: start gold +20, Full Coffers +15")


func test_gold_log_lines_add_up() -> void:
	var r: RunState = _run(Profile.new())
	r.gold_log.append(["win", 5, "night 1"])
	r.gold += 5
	var lines: PackedStringArray = DayScreen.gold_log_lines(r)
	assert_string_contains(lines[0], "Gold in 25")
	assert_string_contains(lines[0], "Left 25")


func test_heart3_backup() -> void:
	var p := Profile.new()
	var isolde: UnitData = cs.unit_by_id(&"knight_commander")
	# Run A: she reaches 60 points without the challenge -> the backup is armed at run end.
	p.bonds[isolde.id] = 55
	var a: RunState = _run(p)
	a.add_bond(isolde, 10, "night 1")
	assert_eq(a.bond_total(isolde.id), 65)
	a.arm_backups(p)
	assert_true(p.heart3_armed.has(isolde.id))
	assert_false(a.backup_on, "not in the same run")
	# Run B with her as partner: 4 wins with her on the board open Heart 3.
	p.bonds[isolde.id] = 65
	var b: RunState = _run(p)
	assert_true(b.backup_on)
	assert_eq(b.open_stage(isolde), 2, "Heart 3 waits for the challenge")
	b._check_backup(_won_night(b))
	assert_true(b.heart3_done.has(isolde.id), "she tells you anyway")
	assert_eq(b.open_stage(isolde), 3)
	assert_string_contains(DayScreen.run_end_more_text(b, p), "Heart 3 backup (Isolde): done")
	# Another partner: no backup.
	var c: RunState = _run(p, &"court_mage")
	assert_false(c.backup_on)
	var q: RunState = RunState.from_dict(cs, dc, JSON.parse_string(JSON.stringify(b.to_dict())))
	assert_true(q.backup_on)
	assert_eq(q.backup_wins, b.backup_wins)
	var p2: Profile = Profile.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	assert_true(p2.heart3_armed.has(isolde.id))


func test_backup_counts_only_wins_with_her_on_board() -> void:
	var p := Profile.new()
	p.bonds[&"knight_commander"] = 65
	p.heart3_armed.append(&"knight_commander")
	var r: RunState = _run(p)
	var ns := NightState.new(cs, r.night_options())
	for f: int in 3:
		var fr := FightResult.new()
		fr.outcome = FightResult.Outcome.WIN
		ns.results.append(fr)
		ns.fight_boards.append(PackedStringArray(["*knight_commander"]))
	var lost := FightResult.new()
	lost.outcome = FightResult.Outcome.LOSS_WIPED
	ns.results.append(lost)
	ns.fight_boards.append(PackedStringArray(["*knight_commander"]))
	var benched := FightResult.new()
	benched.outcome = FightResult.Outcome.WIN
	ns.results.append(benched)
	ns.fight_boards.append(PackedStringArray(["court_mage"]))
	r._check_backup(ns)
	assert_eq(r.backup_wins, 3)
	assert_false(r.heart3_done.has(&"knight_commander"))
	assert_string_contains(DayScreen.run_end_more_text(r, p), "3/4 wins")
