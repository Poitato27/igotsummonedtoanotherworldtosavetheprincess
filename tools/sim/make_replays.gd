## Writes the bot replay fixtures in tests/replays/ (GDD §8c, M2b). Run it again when game data
## changes (a save from other data is refused, so old fixtures fail with a clear message):
##   godot --headless --path . --script res://tools/sim/make_replays.gd
extends SceneTree

const DIR: String = "res://tests/replays"


func _init() -> void:
	var cs: ContentSet = load("res://data/run1_content.tres")
	var n: int = 0
	for old: String in DirAccess.get_files_at(DIR):
		if old.begins_with("bot_") and old.ends_with(".json"):
			DirAccess.remove_absolute(DIR.path_join(old))
	# One full run per bot (4 nights each, or fewer if the castle falls).
	for k: Bot.Kind in [Bot.Kind.B0, Bot.Kind.B1, Bot.Kind.B2]:
		var r: Dictionary = RunSim.play_run(cs, k, 4242 + int(k), 3, true)
		var night: int = 1
		for sv: Dictionary in r["saves"]:
			n += _write("bot_%s_night%d.json" % [Bot.kind_name(k).to_lower(), night], cs, sv)
			night += 1
	# The chase bots (D10, D13).
	for spec: Array in [[Bot.Kind.FOCUS, 2, 4, 30, 3], [Bot.Kind.ALL_IN, 1, 3, 20, 1]]:
		var o := NightOptions.new()
		o.run_seed = 777
		o.night = spec[1]
		o.start_level = spec[2]
		o.start_gold = spec[3]
		o.partner = &"knight_commander"
		o.night_effect = NightOptions.ROLL
		o.enemy_type = NightOptions.ROLL
		var ns := NightState.new(cs, o)
		var bot: Bot = Bot.make(spec[0], 777)
		bot.target = RunSim.pick_target(ns, spec[4], 777)
		RunSim.play(ns, bot)
		n += _write("bot_%s_night%d.json" % [Bot.kind_name(spec[0]).to_lower(), spec[1]], cs, SaveSystem.make_save(cs, ns))
	print("wrote %d replay fixtures" % n)
	quit()


func _write(file: String, cs: ContentSet, save: Dictionary) -> int:
	var ns: NightState = SaveSystem.restore(cs, JSON.parse_string(JSON.stringify(save)))
	assert(ns != null)
	save["expect"] = {"gold": ns.gold, "castle": ns.castle.castle_health, "fights": ns.results.size()}
	SaveSystem.write(DIR.path_join(file), save)
	return 1
