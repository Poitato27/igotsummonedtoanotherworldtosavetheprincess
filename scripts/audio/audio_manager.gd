## Plays every sound in the game (autoload "AudioManager", see project.godot). GDD §10b Sound.
##
## Game code calls it through the static helper Audio (scripts/audio/audio.gd):
##   Audio.play("buy")              # one-shot sound effect (UI, SFX or a Music stinger)
##   Audio.music("fight")           # loop, cross-fades from the current track
##   Audio.ambience("amb_night")    # background loop on the Ambience bus
##
## Ids, files, buses and volumes come from audio/audio_manifest.json (SoundBank). The buses are in
## default_bus_layout.tres and match the Settings sliders (Settings.BUSES); Settings.apply_audio() sets
## their volume. Nothing in combat/ or night/ may call this (the fight sim stays pure; a test checks).
##
## Editor wiring: none. The autoload is registered in project.godot.
extends Node

## Every sound that starts (one-shots, music, ambience). tools/dev/sound_trace.gd prints these.
signal played(id: String)

const POOL_SIZE: int = 24
const MUSIC_FADE: float = 1.2
const AMBIENCE_FADE: float = 2.0
## How far music dips under a stinger (win, lose, night horn), in dB.
const STINGER_DIP_DB: float = -14.0
## Random pitch change for fight sounds, so 50 sword hits don't sound like one sample (+-4%).
const PITCH_JITTER: float = 0.04
const SILENT_DB: float = -60.0

var _voice: AudioStreamPlayer
var bank: SoundBank
var limiter := SoundLimiter.new()
var music_id: String = ""
var ambience_id: String = ""

var _pool: Array[AudioStreamPlayer] = []
var _next: int = 0
var _music: Array[AudioStreamPlayer] = []   # two players for cross-fades
var _music_on: int = 0
var _ambience: AudioStreamPlayer
var _music_tween: Tween
var _amb_tween: Tween
var _dip_tween: Tween
var _dip_db: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # menus and the pause screen still click
	bank = SoundBank.new()
	Settings.current().apply_audio()
	for i: int in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.name = "Sfx%d" % i
		add_child(p)
		_pool.append(p)
	for i: int in 2:
		var m := AudioStreamPlayer.new()
		m.name = "Music%d" % i
		m.bus = &"Music"
		m.volume_db = SILENT_DB
		add_child(m)
		_music.append(m)
	_ambience = AudioStreamPlayer.new()
	_ambience.name = "Ambience"
	_ambience.bus = &"Ambience"
	_ambience.volume_db = SILENT_DB
	add_child(_ambience)


# ================================================================ one-shots

## Plays a one-shot. Returns false when the id is unknown, has no file yet, or the limiter said no.
func play(id: String, pitch: float = 1.0) -> bool:
	if bank == null or not bank.has(id) or bank.loops(id):
		return false
	var now: int = Time.get_ticks_msec()
	var len_ms: int = int(bank.seconds(id) * 1000.0)
	if not limiter.allow(id, now, bank.max_voices(id), bank.gap_ms(id), len_ms):
		return false
	var s: AudioStream = bank.stream(id)
	if s == null:
		return false
	var p: AudioStreamPlayer = _free_player()
	p.stream = s
	p.bus = StringName(bank.bus(id))
	p.volume_db = bank.volume_db(id)
	var jitter: float = PITCH_JITTER if bank.bus(id) == "SFX" else 0.0
	p.pitch_scale = pitch * (1.0 + _rng.randf_range(-jitter, jitter))
	p.play()
	played.emit(id)
	if bank.is_stinger(id):
		_dip_music(bank.seconds(id))
	return true


## Plays one voice line on the Voice bus, cutting the one before it (never two at once).
func play_voice(path: String) -> bool:
	if not ResourceLoader.exists(path):
		return false
	var s: AudioStream = load(path) as AudioStream
	if s == null:
		return false
	if _voice == null:
		_voice = AudioStreamPlayer.new()
		_voice.name = "VoiceLine"
		_voice.bus = &"Voice"
		add_child(_voice)
	_voice.stop()
	_voice.stream = s
	_voice.play()
	return true


func _free_player() -> AudioStreamPlayer:
	for k: int in POOL_SIZE:
		var p: AudioStreamPlayer = _pool[(_next + k) % POOL_SIZE]
		if not p.playing:
			_next = (_next + k + 1) % POOL_SIZE
			return p
	# All busy: take the oldest slot (round robin).
	var q: AudioStreamPlayer = _pool[_next]
	_next = (_next + 1) % POOL_SIZE
	q.stop()
	return q


# ================================================================ music

## Cross-fades to a music loop. Same id again = nothing. "" = fade out.
func play_music(id: String, fade: float = MUSIC_FADE) -> void:
	if id == music_id:
		return
	var s: AudioStream = bank.stream(id) if id != "" else null
	if id != "" and s == null:
		return
	music_id = id
	var old: AudioStreamPlayer = _music[_music_on]
	_music_on = 1 - _music_on
	var cur: AudioStreamPlayer = _music[_music_on]
	if _music_tween != null:
		_music_tween.kill()
	if not old.playing and s == null:
		return
	_music_tween = create_tween().set_parallel(true)
	if old.playing:
		_music_tween.tween_property(old, "volume_db", SILENT_DB, fade)
		_music_tween.chain().tween_callback(old.stop)
	if s != null:
		cur.stream = s
		cur.volume_db = SILENT_DB
		cur.play()
		played.emit(id)
		_music_tween.tween_property(cur, "volume_db", bank.volume_db(id) + _dip_db, fade).set_trans(Tween.TRANS_SINE)


func stop_music(fade: float = MUSIC_FADE) -> void:
	play_music("", fade)


## Music dips while a stinger plays, then comes back.
func _dip_music(sec: float) -> void:
	if _dip_tween != null:
		_dip_tween.kill()
	_dip_tween = create_tween()
	_dip_tween.tween_method(_set_dip, _dip_db, STINGER_DIP_DB, 0.15)
	_dip_tween.tween_interval(maxf(0.2, sec - 0.6))
	_dip_tween.tween_method(_set_dip, STINGER_DIP_DB, 0.0, 1.0)


func _set_dip(db: float) -> void:
	_dip_db = db
	if music_id == "":
		return
	var cur: AudioStreamPlayer = _music[_music_on]
	if _music_tween == null or not _music_tween.is_running():
		cur.volume_db = bank.volume_db(music_id) + db


# ================================================================ ambience

func play_ambience(id: String, fade: float = AMBIENCE_FADE) -> void:
	if id == ambience_id:
		return
	ambience_id = id
	if _amb_tween != null:
		_amb_tween.kill()
	var s: AudioStream = bank.stream(id) if id != "" else null
	if not _ambience.playing and s == null:
		return
	_amb_tween = create_tween()
	if _ambience.playing:
		_amb_tween.tween_property(_ambience, "volume_db", SILENT_DB, fade * 0.5)
		_amb_tween.tween_callback(_ambience.stop)
	if s == null:
		return
	_amb_tween.tween_callback(func() -> void:
		_ambience.stream = s
		_ambience.volume_db = SILENT_DB
		_ambience.play())
	played.emit(id)
	_amb_tween.tween_property(_ambience, "volume_db", bank.volume_db(id), fade).set_trans(Tween.TRANS_SINE)


func stop_ambience(fade: float = AMBIENCE_FADE) -> void:
	play_ambience("", fade)


# ================================================================ settings and focus

## Settings menu: a short sample on the bus whose slider just moved, so the player hears the level.
func preview(bus_name: String) -> void:
	match bus_name:
		"SFX":
			play("hit_sword")
		"UI":
			pass   # the menu already clicks on every change
		"Voice":
			pass   # no voice line to preview until lines are baked


## GDD §10: mute when the window loses focus (Settings > Mute when not focused).
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if Settings.current().mute_unfocused:
			AudioServer.set_bus_mute(0, true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		AudioServer.set_bus_mute(0, Settings.current().volume.get("Master", 80) == 0)
