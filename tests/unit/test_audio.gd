## Sound (GDD §10b): buses match the Settings sliders, every sound id the code plays has a file, loops
## loop, the limiter caps pile-ups, and the fight sim / night rules never touch audio.
extends GutTest

const CODE_DIRS: Array[String] = ["res://scenes/", "res://scripts/"]


func test_buses_match_settings_sliders() -> void:
	assert_eq(AudioServer.bus_count, Settings.BUSES.size(), "default_bus_layout.tres has one bus per slider")
	for i: int in Settings.BUSES.size():
		assert_eq(AudioServer.get_bus_name(i), Settings.BUSES[i], "bus %d" % i)
	for i: int in range(1, AudioServer.bus_count):
		assert_eq(AudioServer.get_bus_send(i), &"Master", "%s goes to Master" % AudioServer.get_bus_name(i))


func test_music_ducks_under_voice() -> void:
	var music: int = AudioServer.get_bus_index("Music")
	var found: bool = false
	for e: int in AudioServer.get_bus_effect_count(music):
		var fx: AudioEffect = AudioServer.get_bus_effect(music, e)
		if fx is AudioEffectCompressor and (fx as AudioEffectCompressor).sidechain == &"Voice":
			found = true
	assert_true(found, "Music bus has a compressor keyed by the Voice bus")


func test_every_manifest_entry_has_a_file_and_a_known_bus() -> void:
	var bank := SoundBank.new()
	assert_gt(bank.ids().size(), 30)
	for id: String in bank.ids():
		assert_true(ResourceLoader.exists(bank.path(id)), "%s -> %s" % [id, bank.path(id)])
		assert_true(Settings.BUSES.has(bank.bus(id)), "%s bus %s" % [id, bank.bus(id)])
		assert_not_null(bank.stream(id), id)
		assert_gt(bank.seconds(id), 0.0, id)


func test_music_and_ambience_loop() -> void:
	var bank := SoundBank.new()
	for id: String in bank.ids("music") + bank.ids("ambience"):
		assert_true(bank.loops(id), id)
		var s: AudioStream = bank.stream(id)
		if s is AudioStreamOggVorbis:
			assert_true((s as AudioStreamOggVorbis).loop, "%s loops" % id)
	for id: String in ["menu", "day", "night_prep", "fight", "boss"]:
		assert_eq(bank.section(id), "music", id)
		assert_eq(bank.bus(id), "Music", id)
	for id: String in ["amb_night", "amb_day"]:
		assert_eq(bank.bus(id), "Ambience", id)


func test_every_id_the_code_plays_exists() -> void:
	var bank := SoundBank.new()
	for id: String in NightSounds.USES:
		assert_true(bank.has(id), "NightSounds uses %s" % id)
	var re := RegEx.new()
	re.compile("Audio\\.(?:play|music|ambience)\\(\"([a-z0-9_]+)\"")
	var seen: int = 0
	for f: String in _gd_files():
		for m: RegExMatch in re.search_all(FileAccess.get_file_as_string(f)):
			seen += 1
			assert_true(bank.has(m.get_string(1)), "%s plays %s" % [f, m.get_string(1)])
	assert_gt(seen, 5, "the scan found the AudioManager calls")


func test_sim_and_rules_never_touch_audio() -> void:
	for dir: String in ["res://scripts/combat/", "res://scripts/night/", "res://scripts/core/", "res://scripts/day/"]:
		for f: String in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):
				continue
			var text: String = FileAccess.get_file_as_string(dir + f)
			assert_false(text.contains("AudioManager") or text.contains("Audio."), "%s%s plays no sound" % [dir, f])
			assert_false(text.contains("AudioStreamPlayer"), "%s%s has no players" % [dir, f])


func test_limiter_gap_and_max() -> void:
	var l := SoundLimiter.new()
	assert_true(l.allow("hit", 0, 2, 40, 200))
	assert_false(l.allow("hit", 20, 2, 40, 200), "too soon after the last one")
	assert_true(l.allow("hit", 50, 2, 40, 200))
	assert_false(l.allow("hit", 100, 2, 40, 200), "two already playing")
	assert_eq(l.playing("hit", 100), 2)
	assert_true(l.allow("hit", 210, 2, 40, 200), "the first one ended at 200")
	assert_true(l.allow("other", 210, 2, 40, 200), "ids are counted apart")


func test_audio_manager_plays_and_crossfades() -> void:
	var am: Node = get_tree().root.get_node_or_null("AudioManager")
	assert_not_null(am, "autoload is registered")
	if am == null:
		return
	am.limiter.clear()
	assert_true(am.play("buy"))
	assert_false(am.play("no_such_sound"))
	assert_false(am.play("fight"), "loops don't play as one-shots")
	am.play_music("fight")
	assert_eq(am.music_id, "fight")
	am.play_music("boss")
	assert_eq(am.music_id, "boss")
	am.play_ambience("amb_night")
	assert_eq(am.ambience_id, "amb_night")
	assert_true(am.play("win"), "stinger plays and dips the music")
	am.stop_music(0.01)
	am.stop_ambience(0.01)
	assert_eq(am.music_id, "")


func test_fight_hits_are_capped() -> void:
	var am: Node = get_tree().root.get_node_or_null("AudioManager")
	if am == null:
		fail_test("no autoload")
		return
	am.limiter.clear()
	var played: int = 0
	for i: int in 20:
		if am.play("hit_sword"):
			played += 1
	assert_eq(played, 1, "20 hits in one frame = 1 sound (gap rule)")


func _gd_files() -> Array[String]:
	var out: Array[String] = []
	var todo: Array[String] = CODE_DIRS.duplicate()
	while not todo.is_empty():
		var d: String = todo.pop_back()
		for sub: String in DirAccess.get_directories_at(d):
			todo.append(d + sub + "/")
		for f: String in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				out.append(d + f)
	return out
