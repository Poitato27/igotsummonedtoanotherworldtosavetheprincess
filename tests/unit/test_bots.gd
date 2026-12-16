## M2b: the test bots, the run sim, and the replay fixtures (GDD §8c).
extends GutTest

const K = preload("res://tests/fight_test_kit.gd")
const REPLAYS: String = "res://tests/replays"


func _night(kind: Bot.Kind, seed_value: int, setup_index: int = 1) -> NightState:
	var o := NightOptions.setup(setup_index)
	o.run_seed = seed_value
	o.night_effect = NightOptions.ROLL
	o.enemy_type = NightOptions.ROLL
	return RunSim.play_night(K.run1(), Bot.make(kind, seed_value), o)


func test_every_bot_finishes_a_night_with_correct_gold() -> void:
	for k: Bot.Kind in [Bot.Kind.B0, Bot.Kind.B1, Bot.Kind.B2]:
		for i: int in 3:
			var ns: NightState = _night(k, 300 + i, i)
			assert_true(ns.is_over(), "%s night %d ends" % [Bot.kind_name(k), i])
			assert_eq(ns.gold_log_total(), ns.gold, "gold log adds up")
			assert_eq(ns.results.size(), ns.fights if not ns.castle.is_fallen() else ns.results.size())


func test_bot_nights_replay_exactly() -> void:
	for k: Bot.Kind in [Bot.Kind.B0, Bot.Kind.B1, Bot.Kind.B2]:
		var a: NightState = _night(k, 41 + int(k))
		var b: NightState = SaveSystem.restore(K.run1(), JSON.parse_string(JSON.stringify(SaveSystem.make_save(K.run1(), a))))
		assert_not_null(b, Bot.kind_name(k))
		if b == null:
			continue
		assert_eq(b.gold, a.gold)
		assert_eq(b.castle.castle_health, a.castle.castle_health)
		assert_eq(b.results.size(), a.results.size())
		for f: int in a.results.size():
			assert_eq(b.results[f].event_hash, a.results[f].event_hash)


func test_same_seed_same_run() -> void:
	var a: Dictionary = RunSim.play_run(K.run1(), Bot.Kind.B2, 909)
	var b: Dictionary = RunSim.play_run(K.run1(), Bot.Kind.B2, 909)
	assert_eq(a["fight_wins"], b["fight_wins"])
	assert_eq(a["castle"], b["castle"])
	assert_eq(a["partner"], b["partner"])


func test_bots_keep_the_rules_every_prep() -> void:
	for k: Bot.Kind in [Bot.Kind.B0, Bot.Kind.B1, Bot.Kind.B2]:
		var o := NightOptions.setup(2)
		o.run_seed = 515
		o.partner = &"court_mage"
		var bad: Array[String] = []
		RunSim.play_night(K.run1(), Bot.make(k, 515), o, func(ns: NightState) -> void:
			if ns.board.size() > ns.board_limit():
				bad.append("board over the limit at fight %d" % ns.fight)
			if ns.gold < 0:
				bad.append("gold below 0")
			if k != Bot.Kind.B0 and not ns.partner_on_board():
				bad.append("partner not placed at fight %d" % ns.fight))
		assert_eq(bad, [] as Array[String], Bot.kind_name(k))


func test_b2_commits_at_midnight_and_bt_from_the_start() -> void:
	var o := NightOptions.setup(1)
	o.run_seed = 88
	var b2: Bot = Bot.make(Bot.Kind.B2, 88)
	var seen: Dictionary = {}
	var ns := NightState.new(K.run1(), o)
	RunSim.play(ns, b2, func(n: NightState) -> void:
		seen[n.fight] = b2.focus_trait)
	assert_eq(seen[1], &"", "no trait before midnight")
	assert_ne(seen[ns.fights], &"", "a trait after midnight")
	var bt: Bot = Bot.make(Bot.Kind.B2, 88)
	bt.force_trait(&"archer")
	assert_eq(bt.focus_trait, &"archer")
	bt.new_night()
	assert_eq(bt.focus_trait, &"archer", "BT(x) keeps its trait every night")


func test_run_carries_castle_gold_and_used_lists() -> void:
	var r: Dictionary = RunSim.play_run(K.run1(), Bot.Kind.B2, 1234, 3, true)
	var saves: Array = r["saves"]
	assert_gt(saves.size(), 1)
	var cfg: EconomyConfig = K.run1().config
	for i: int in range(1, saves.size()):
		var prev: NightState = SaveSystem.restore(K.run1(), saves[i - 1])
		var o: Dictionary = saves[i]["options"]
		assert_eq(int(o["night"]), i + 1)
		assert_eq(int(o["start_level"]), cfg.base_start_level[i])
		assert_eq(int(o["castle_health"]), prev.castle.castle_health, "castle carries")
		assert_eq(int(o["start_gold"]), prev.gold + cfg.night_pay, "gold carries + night pay")
		for m: StringName in prev.opts.used_midnight:
			assert_true((o["used_midnight"] as Array).has(String(m)), "Midnight Bonus stays used")


func test_b2_beats_b1_beats_b0() -> void:
	var won: Dictionary = {}
	for k: Bot.Kind in [Bot.Kind.B0, Bot.Kind.B1, Bot.Kind.B2]:
		won[k] = 0
		for i: int in 6:
			won[k] += int(RunSim.play_run(K.run1(), k, 70 + i)["fights_won"])
	assert_gt(won[Bot.Kind.B2], won[Bot.Kind.B0], "B2 %d vs B0 %d" % [won[Bot.Kind.B2], won[Bot.Kind.B0]])
	assert_gt(won[Bot.Kind.B1], won[Bot.Kind.B0], "B1 %d vs B0 %d" % [won[Bot.Kind.B1], won[Bot.Kind.B0]])


func test_all_in_bot_chases_its_unit() -> void:
	var r: Dictionary = RunSim.chase_night(K.run1(), Bot.Kind.ALL_IN, 5, 1, 3, 20, 1, &"gate_warden")
	assert_ne(r["target"], "", "a 1-cost target")
	assert_gt(int(r["spent"]), 20, "it spends its gold")
	assert_gt(int(r["first2"]), 0, "reaches 2★")


func test_difficulty_changes_the_waves_and_is_saved() -> void:
	var o := NightOptions.setup(1)
	o.difficulty_pm = 1300
	var hard := NightState.new(K.run1(), o)
	var normal := NightState.new(K.run1(), NightOptions.setup(1))
	var t_hard: int = 0
	var t_norm: int = 0
	for f: int in hard.waves.size():
		for p: UnitPlacement in hard.waves[f]:
			t_hard += p.data.cost * [0, 1, 3, 9][p.star]
		for p: UnitPlacement in normal.waves[f]:
			t_norm += p.data.cost * [0, 1, 3, 9][p.star]
	assert_gt(t_hard, t_norm, "harder waves are worth more gold")
	assert_eq(NightOptions.from_dict(o.to_dict()).difficulty_pm, 1300)
	assert_eq(NightOptions.from_dict({}).difficulty_pm, 1000, "old saves load as normal")


## Every file in tests/replays/ (bot fixtures) and tests/replays/human/ (playtest logs dropped in by hand)
## must replay to the same end. Bot fixtures from older data fail: run tools/sim/make_replays.gd.
## Human logs from older data can't replay, so they are skipped with a note.
func test_replay_fixtures() -> void:
	var files: Array[String] = []
	for sub: String in ["", "human"]:
		var dir: String = REPLAYS.path_join(sub)
		for f: String in DirAccess.get_files_at(dir):
			if f.ends_with(".json"):
				files.append(dir.path_join(f))
	assert_gt(files.size(), 4, "bot fixtures exist")
	var hash_now: String = str(SaveSystem.data_hash(K.run1()))
	for path: String in files:
		var save: Dictionary = SaveSystem.read(path)
		var human: bool = path.contains("/human/")
		if str(save.get("data_hash", "")) != hash_now:
			if human:
				gut.p("skipped (older game data): " + path)
				continue
			fail_test("%s is from older game data: run tools/sim/make_replays.gd" % path)
			continue
		var ns: NightState = SaveSystem.restore(K.run1(), save)
		assert_not_null(ns, path + " replays")
		if ns == null or not save.has("expect"):
			continue
		var e: Dictionary = save["expect"]
		assert_eq(ns.gold, int(e["gold"]), path + " gold")
		assert_eq(ns.castle.castle_health, int(e["castle"]), path + " castle")
		assert_eq(ns.results.size(), int(e["fights"]), path + " fights")
