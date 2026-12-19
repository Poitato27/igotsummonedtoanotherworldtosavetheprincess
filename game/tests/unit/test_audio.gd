## Sound hookup (GDD section 9, "Sound and voice"): every sound id has a file, music follows the screen and
## the fight, stings and effects play, busy effects are thinned out, voice is optional.
extends GutTest


func _audio() -> AudioDirector:
	return AudioDirector.get_director()


func test_autoload_is_there() -> void:
	assert_not_null(_audio(), "the Audio autoload runs")


func test_every_sound_has_a_file_that_loads() -> void:
	var a := _audio()
	assert_gt(a.sounds.size(), 20)
	for id: StringName in a.sounds:
		var info: Dictionary = a.sounds[id]
		assert_true(String(info.get("kind", "")) in ["music", "ambience", "sting", "sfx"], "%s has a kind" % id)
		assert_ne(String(info.get("want", "")), "", "%s says what the real sound should be" % id)
		assert_ne(a.path_for(id), "", "%s has a file (real or placeholder)" % id)
		assert_not_null(a.stream(id), "%s loads" % id)


func test_music_and_ambience_loop() -> void:
	var a := _audio()
	for id: StringName in [&"music_day", &"music_night_calm", &"music_night_tense", &"music_boss", &"amb_dawn", &"amb_night"]:
		var s: AudioStream = a.stream(id)
		if s is AudioStreamOggVorbis:
			assert_true((s as AudioStreamOggVorbis).loop, "%s loops" % id)


func test_gdd_sound_list_is_covered() -> void:
	# GDD section 9: day and night themes (calm and tense layers), boss theme, stings for wins, losses and
	# hearts, dawn and night ambience.
	var a := _audio()
	for id: StringName in [&"music_day", &"music_night_calm", &"music_night_tense", &"music_boss",
			&"sting_win", &"sting_loss", &"sting_heart", &"amb_dawn", &"amb_night"]:
		assert_true(a.sounds.has(id), "%s is in the sound list" % id)


func test_night_layers_have_the_same_length() -> void:
	var a := _audio()
	assert_almost_eq(a.stream(&"music_night_calm").get_length(), a.stream(&"music_night_tense").get_length(), 0.05,
			"the two night layers stay in step")


func test_every_screen_mood_is_a_real_scene() -> void:
	for path: String in AudioDirector.SCREEN_MOOD:
		assert_true(ResourceLoader.exists(path), path)
		var mood: Array = AudioDirector.SCREEN_MOOD[path]
		assert_false(AudioDirector.theme_layers(mood[0]).is_empty(), "%s has a theme" % path)
		assert_true(_audio().sounds.has(mood[1]), "%s has an ambience" % path)


func test_buses_are_there() -> void:
	for bus: StringName in [&"Music", &"SFX", &"Voice"]:
		assert_gte(AudioServer.get_bus_index(bus), 0, "%s bus" % bus)


func test_fight_moves_the_music() -> void:
	var a := _audio()
	var keep: StringName = a.music_now
	a.set_music(&"night")
	assert_eq(a.music_now, &"night")
	AudioDirector.fight_started(false)
	assert_eq(a.tension, 1.0, "the tense layer comes in")
	AudioDirector.fight_ended(true)
	assert_eq(a.tension, 0.0)
	assert_eq(a.last_cue, &"sting_win")
	AudioDirector.boss_card()
	assert_eq(a.music_now, &"boss")
	assert_eq(a.last_cue, &"sting_boss")
	AudioDirector.fight_started(true)
	assert_eq(a.music_now, &"boss")
	AudioDirector.fight_ended(false, true)
	assert_eq(a.music_now, &"night", "back to the night theme after the boss fight")
	assert_eq(a.last_cue, &"wall_hit", "the castle took damage")
	a.set_music(keep)


func test_busy_effects_are_thinned_out() -> void:
	var a := _audio()
	var before: int = int(a.cue_count.get(&"hit_melee", 0))
	for i: int in 5:
		AudioDirector.cue(&"hit_melee")
	assert_eq(int(a.cue_count.get(&"hit_melee", 0)) - before, 1, "five hits in one frame play once")
	var b2: int = int(a.cue_count.get(&"buy", 0))
	AudioDirector.cue(&"buy")
	AudioDirector.cue(&"buy")
	assert_eq(int(a.cue_count.get(&"buy", 0)) - b2, 2, "buys are never thinned")


func test_unknown_id_is_skipped() -> void:
	var a := _audio()
	var last: StringName = a.last_cue
	a.play(&"no_such_sound")
	assert_eq(a.last_cue, last)


func test_missing_voice_line_is_silent() -> void:
	assert_false(AudioDirector.say(&"isolde", "no_such_line"), "an unbaked line returns false")
	assert_eq(_audio().voice_path(&"isolde", "no_such_line"), "")


func test_heart_scene_beats_get_voice_ids() -> void:
	var scene: Array[Dictionary] = [{"who": "", "line": "The kitchen."}, {"who": "isolde", "line": "\"Hello.\""},
			{"who": "you", "line": "\"Hi.\""}]
	var p := EveningPlayer.make_scene(null, scene, "Heart 1", "heart_1")
	assert_eq(p.voice_ids, ["", "isolde/heart_1_02", ""] as Array[String])
	p.free()
	var q := EveningPlayer.make_scene(null, scene, "Heart 1")
	assert_eq(q.voice_ids, ["", "", ""] as Array[String], "no voice key: no voice")
	q.free()


func test_speakers_match_the_voice_tools() -> void:
	var f := FileAccess.open(ProjectSettings.globalize_path("res://").path_join("../tools/voice/voices.json").simplify_path(), FileAccess.READ)
	if f == null:
		pass_test("tools folder not reachable from res://")
		return
	var voices: Dictionary = JSON.parse_string(f.get_as_text())
	for id: StringName in AudioDirector.SPEAKERS:
		assert_true(voices.has(String(AudioDirector.SPEAKERS[id]).to_upper()), "%s speaker is in voices.json" % id)


func test_buttons_click() -> void:
	var a := _audio()
	var b := IronButton.new()
	add_child_autofree(b)
	var n: int = int(a.cue_count.get(&"ui_click", 0))
	await get_tree().create_timer(0.05).timeout
	b.pressed.emit()
	assert_eq(int(a.cue_count.get(&"ui_click", 0)), n + 1)


func test_settings_have_music_and_effects_rows() -> void:
	var p := SettingsPanel.new()
	add_child_autofree(p)
	await get_tree().process_frame
	var ids: Array = []
	for r: Node in p._rows.get_children():
		ids.append(r.get("id"))
	assert_has(ids, &"music_volume")
	assert_has(ids, &"sfx_volume")
	assert_eq(Settings.new().voice_volume(), 1.0)
