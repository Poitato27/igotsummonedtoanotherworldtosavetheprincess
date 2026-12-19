## Heroine nights (GDD sections 5 and 15): the run's advisor brings her night to one normal night, its rule
## only works if she fights, and she gives +2 bond at the dawn after it.
extends GutTest

const NORMAL_NIGHTS: Array[int] = [2, 4, 6, 7, 9]

var _saved_profile: Profile


func before_each() -> void:
	Game.run = null
	Game.night = null
	StoryText.reset("")
	_saved_profile = Game.profile
	Game.profile = Profile.new()
	Game.profile.path = "user://test_heroine_nights_profile.json"


func after_each() -> void:
	Game.profile = _saved_profile
	Game.run = null
	Game.night = null


func after_all() -> void:
	StoryText.reset(StoryText.SEEN_PATH)
	StoryText._seen_loaded = false
	if FileAccess.file_exists("user://test_heroine_nights_profile.json"):
		DirAccess.remove_absolute("user://test_heroine_nights_profile.json")


func _run(advisor: StringName, seed_: int = 7) -> RunState:
	var r := RunState.new(FightKit.content(), seed_, advisor)
	r.skip_first_night()
	return r


func _unit(id: StringName) -> UnitData:
	return FightKit.content().unit_by_id(id)


func _result(won: bool) -> FightResult:
	var r := FightResult.new()
	r.outcome = FightResult.Outcome.WIN if won else FightResult.Outcome.LOSS_WIPED
	return r


func test_every_heroine_has_a_small_night_in_data() -> void:
	var rc := RunContent.default()
	for h: StringName in Bond.HEROINES:
		var hn: NightModifierData = rc.heroine_night(h)
		assert_not_null(hn, "%s has a heroine night" % h)
		if hn == null:
			continue
		assert_ne(hn.kind, NightModifierData.Kind.HURT, "a heroine night is a Help or a Twist")
		assert_ne(hn.effect, NightModifierData.Effect.NONE)
		var d: UnitData = _unit(h)
		assert_true(hn.rule_text.begins_with("If %s fights, " % d.short_name), hn.rule_text)
		assert_false(hn.rule_text.contains("{"))
		assert_false(rc.modifiers.has(hn), "not in the normal pool")


func test_her_night_is_on_one_normal_night_only() -> void:
	for h: StringName in Bond.HEROINES:
		var seen: Dictionary = {}
		for seed_: int in 60:
			var run := _run(h, seed_)
			var hn: NightModifierData = run.rc.heroine_night(h)
			assert_true(NORMAL_NIGHTS.has(run.heroine_night), "%s seed %d: night %d is normal" % [h, seed_, run.heroine_night])
			seen[run.heroine_night] = true
			for n: int in range(1, 11):
				if n == run.heroine_night:
					assert_eq(run.modifiers_for(n), [hn] as Array[NightModifierData], "her night takes the night's modifier")
					assert_eq(run.heroine_mod(n), hn)
				else:
					assert_null(run.heroine_mod(n), "%s seed %d: only one heroine night (night %d)" % [h, seed_, n])
			assert_eq(_run(h, seed_).heroine_night, run.heroine_night, "the same seed puts it on the same night")
		assert_eq(seen.size(), 5, "%s's night lands on each of 2, 4, 6, 7 and 9" % h)


## Night state on her night, with `with_her` on the board (or on the bench) and Nell in the front row,
## Lira in the back row.
func _her_night(h: StringName, with_her: bool) -> NightState:
	var run := _run(h)
	run.night = run.heroine_night
	run.board.clear()
	run.board[Hex.index(Vector2i(2, Hex.PLAYER_FIRST_ROW))] = OwnedUnit.new(_unit(&"nell"), 1, 1)
	run.board[Hex.index(Vector2i(2, Hex.BACK_ROW))] = OwnedUnit.new(_unit(&"lira"), 1, 1)
	if with_her:
		run.board[Hex.index(Vector2i(4, 5))] = OwnedUnit.new(_unit(h), 1, 1)
	else:
		run.bench[0] = OwnedUnit.new(_unit(h), 1, 1)
	return NightState.new(run)


func _placement(s: FightSetup, id: StringName) -> UnitPlacement:
	for p: UnitPlacement in s.player:
		if p.data.id == id:
			return p
	return null


func test_her_rule_only_works_if_she_fights() -> void:
	for h: StringName in Bond.HEROINES:
		for with_her: bool in [true, false]:
			var ns := _her_night(h, with_her)
			var s := ns.start_fight()
			var front: UnitPlacement = _placement(s, &"nell")
			var back: UnitPlacement = _placement(s, &"lira")
			var her: UnitPlacement = _placement(s, h)
			var on: bool = with_her
			assert_eq(ns.heroine_fights(), on)
			var tag: String = "%s %s" % [h, "fights" if on else "on the bench"]
			match h:
				&"isolde":
					assert_eq(front.armor_flat, 8 if on else 0, tag + ": front row armor")
					assert_eq(back.armor_flat, 0, tag + ": not the back row")
				&"kes":
					if on:
						assert_eq(her.bonus(Stat.Kind.ATTACK_SPEED), 250, tag)
						assert_eq(her.bonus(Stat.Kind.HEALTH), -150, tag)
					assert_eq(front.bonus(Stat.Kind.ATTACK_SPEED), 0, tag + ": only Kes")
				&"greta":
					var plain: int = RunState.econ().gold_per_fight + RunState.econ().gold_win
					assert_eq(ns.gold_if_win(), plain + (1 if on else 0), tag + ": gold for a win")
					assert_eq(ns.run.modifier_effect(ns.run.night, NightModifierData.Effect.GOLD_PER_WIN), 0, "never without her")
				&"maren":
					assert_eq(front.start_mana, 10 if on else 0, tag + ": start mana")
					assert_eq(back.start_mana, 10 if on else 0, tag + ": start mana")
				&"elodie":
					assert_eq(front.bonus(Stat.Kind.HEALTH), 50 if on else 0, tag + ": health")
				&"sera":
					if on:
						assert_eq(her.bonus(Stat.Kind.ATTACK), 250, tag)
						assert_eq(her.bonus(Stat.Kind.ARMOR), -250, tag)
					assert_eq(front.bonus(Stat.Kind.ATTACK), 0, tag + ": only Sera")
				&"wren":
					assert_eq(back.shield_pm, 100 if on else 0, tag + ": back row shield")
					assert_eq(front.shield_pm, 0, tag + ": not the front row")
				&"astrid":
					for e: UnitPlacement in s.enemies:
						assert_eq(e.bonus(Stat.Kind.ATTACK_SPEED), -100 if on else 0, tag + ": enemies slower")
					assert_eq(front.bonus(Stat.Kind.ATTACK_SPEED), -100 if on else 0, tag + ": yours slower")


func test_her_rule_is_off_on_other_nights() -> void:
	var run := _run(&"maren")
	run.night = 2 if run.heroine_night != 2 else 4
	run.board.clear()
	run.board[Hex.index(Vector2i(2, 4))] = OwnedUnit.new(_unit(&"maren"), 1, 1)
	var s := NightState.new(run).start_fight()
	assert_eq(s.player[0].start_mana, 0)


func _play_night(run: RunState, n: int, won: bool) -> void:
	run.night = n
	run.castle_health = run.castle_max
	var ns := run.start_night()
	for f: int in ns.fights():
		ns.finish_fight(_result(won))


func test_bond_plus_2_at_the_dawn_after_her_night() -> void:
	for won: bool in [true, false]:
		var run := _run(&"greta")
		var h: int = run.heroine_night
		# She isn't even on the board: the bond comes anyway.
		_play_night(run, h, won)
		assert_eq(run.night, h + 1)
		assert_eq(int(run.bond_due.get(&"greta", 0)), RunState.HEROINE_NIGHT_BOND, "won %s" % won)
		assert_true(run.is_dawn_after_heroine_night())
		var p := Profile.new()
		var before: int = Bond.bond_of(p, &"greta")
		Bond.add(p, run, &"greta", int(run.bond_due[&"greta"]))
		assert_eq(Bond.bond_of(p, &"greta"), before + 2)
	var other := _run(&"greta")
	var n: int = 2 if other.heroine_night != 2 else 4
	_play_night(other, n, false)
	assert_false(other.bond_due.has(&"greta"), "no bond on another night")
	assert_false(other.is_dawn_after_heroine_night())


func test_day_screen_shows_her_night_and_the_bond_line() -> void:
	var run := RunState.new(Game.content, 11, &"wren")
	run.skip_first_night()
	run.night = 1
	Game.run = run
	var scene: Node = (load("res://scenes/day.tscn") as PackedScene).instantiate()
	add_child_autofree(scene)
	await wait_process_frames(2)
	var banner: NightBanner = scene.get("_banner")
	assert_eq(banner.heroine_pip, run.heroine_night - 1, "the run map marks her night from the start")
	assert_true(banner.pip_tips[run.heroine_night - 1].contains("It's Wren's night: Wren holds the gate"), banner.pip_tips[run.heroine_night - 1])
	scene.queue_free()
	# The dawn after her night.
	_play_night(run, run.heroine_night, false)
	var day: Node = (load("res://scenes/day.tscn") as PackedScene).instantiate()
	add_child_autofree(day)
	await wait_process_frames(2)
	var bubble: Control = day.get("_dawn_bubble")
	var text: RichTextLabel = day.get("_dawn_text")
	assert_true(bubble.visible)
	assert_true(text.get_parsed_text().contains("Wren likes you a bit more after her night. (+2 bond)"), text.get_parsed_text())


func test_new_run_shows_her_night() -> void:
	var line: String = preload("res://scenes/new_run.gd").night_line(&"astrid")
	assert_eq(line, "Her night: Astrid's winter court. If Astrid fights, every unit on both sides attacks 10% slower tonight.")
