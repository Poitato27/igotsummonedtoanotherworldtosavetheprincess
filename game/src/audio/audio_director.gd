## Autoload "Audio": music, ambience, stings, sound effects and voiced lines (GDD section 9, "Sound and voice").
##
## Every sound has an id in data/audio/sounds.json. The file for an id is the real one when it's there
## (audio/<kind>/<id>.ogg or .wav), else the placeholder audio/placeholder/<id>.ogg
## (tools/audio/make_placeholders.py). See docs/audio.md.
##
## - Music follows the screen: the day theme on the wall, the castle and the run end; the night theme in
##   the night (and on the title, at dusk); the boss theme from the boss card to the end of the boss fight.
##   The night theme has two layers played together; the tense one fades in while a fight runs.
## - Ambience: dawn wind and birds by day, torches and far drums at night.
## - Stings duck the music for a moment (fight won / lost, heart, boss).
## - Effects: a small pool of players; an effect that plays too often (hits) is thinned out.
## - Voice: lines baked by tools/voice/bake.py into audio/vo/<speaker>/<key>.ogg with audio/vo/vo_manifest.json.
##   voice() returns false when a line isn't baked, so the text simply shows without a voice.
##
## Game code calls the static helpers (AudioDirector.cue(&"buy"), AudioDirector.fight_started(boss)...):
## they do nothing when the autoload isn't there (tools, some tests), so no caller needs to check.
class_name AudioDirector
extends Node

const LIST := "res://data/audio/sounds.json"
const PLACEHOLDER_DIR := "res://audio/placeholder/"
const VO_DIR := "res://audio/vo/"
const VO_MANIFEST := "res://audio/vo/vo_manifest.json"
const KIND_DIRS: Dictionary = {"music": "music", "ambience": "ambience", "sting": "stings", "sfx": "sfx"}
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"
const BUS_VOICE := &"Voice"

## Seconds for music to fade from one theme to the next.
const MUSIC_FADE: float = 1.2
## Seconds for the tense layer to come in at a fight start and leave after it.
const TENSION_FADE: float = 1.5
## How far a sting (or a voiced line) pushes the music down, in dB.
const DUCK_DB: float = -9.0
## Effects that play at most this often (seconds), so a busy fight doesn't turn into noise.
const MIN_GAP: Dictionary = {&"hit_melee": 0.07, &"hit_shot": 0.07, &"heal": 0.12, &"cast": 0.08, &"fall": 0.05, &"ui_click": 0.03}
const SFX_VOICES: int = 10
## Silent volume for a faded-out player.
const SILENT_DB: float = -60.0

## Which music and ambience each screen gets. Screens not listed keep what plays.
const SCREEN_MOOD: Dictionary = {
	"res://scenes/title.tscn": [&"night", &"amb_night"],
	"res://scenes/new_run.tscn": [&"day", &"amb_dawn"],
	"res://scenes/day.tscn": [&"day", &"amb_dawn"],
	"res://scenes/castle.tscn": [&"day", &"amb_dawn"],
	"res://scenes/boon.tscn": [&"day", &"amb_dawn"],
	"res://scenes/run_end.tscn": [&"day", &"amb_dawn"],
	"res://scenes/night.tscn": [&"night", &"amb_night"],
}

## Voice speaker (tools/voice/voices.json) for each unit id.
const SPEAKERS: Dictionary = {
	&"isolde": "knight_commander", &"maren": "court_mage", &"greta": "merc_captain", &"elodie": "royal_physician",
	&"sera": "flame_spellblade", &"wren": "gate_warden", &"kes": "wildfire_scout", &"astrid": "winter_duchess",
	&"malgrave": "enemy_leader",
}

## id -> {"kind", "db", "want"} from sounds.json.
var sounds: Dictionary = {}
## The theme playing now: &"day", &"night", &"boss" or &"" (none).
var music_now: StringName = &""
var ambience_now: StringName = &""
## 0 = calm, 1 = tense (the night theme's tense layer).
var tension: float = 0.0
## Last sound id asked for, and every id asked for since start (tests and the dev tour read these).
var last_cue: StringName = &""
var cue_count: Dictionary = {}

var _streams: Dictionary = {}
var _theme: Dictionary = {}   # &"day" -> [AudioStreamPlayer, ...], one player per layer
var _amb: Dictionary = {}     # &"amb_dawn" -> AudioStreamPlayer
var _sting: AudioStreamPlayer
var _voice: AudioStreamPlayer
var _sfx: Array[AudioStreamPlayer] = []
var _sfx_next: int = 0
var _last_play: Dictionary = {}
var _duck_db: float = 0.0
var _duck_left: float = 0.0
var _vo: Dictionary = {}
var _vo_loaded: bool = false
var _rng := RandomNumberGenerator.new()
var _tweens: Dictionary = {}


# ---------------------------------------------------------------- static helpers (safe without the autoload)

static func get_director() -> AudioDirector:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null(^"Audio") as AudioDirector


## Plays a sting or sound effect by id.
static func cue(id: StringName) -> void:
	var a := get_director()
	if a != null:
		a.play(id)


## A fight starts: the tense layer comes in (or the boss theme for a boss fight).
static func fight_started(boss: bool) -> void:
	var a := get_director()
	if a == null:
		return
	if boss:
		a.set_music(&"boss")
	a.set_tension(1.0)


## A fight ends: the win or loss sting, and a boom on the wall when the castle took damage.
static func fight_ended(won: bool, castle_hit: bool = false) -> void:
	var a := get_director()
	if a == null:
		return
	a.set_tension(0.0)
	if a.music_now == &"boss":
		a.set_music(&"night")
	a.play(&"sting_win" if won else &"sting_loss")
	if castle_hit:
		a.play(&"wall_hit")


## The boss card shows: the boss theme starts and the boss sting hits.
static func boss_card() -> void:
	var a := get_director()
	if a == null:
		return
	a.set_music(&"boss")
	a.play(&"sting_boss")


## A heroine's voiced line, if it's baked. unit_id: &"isolde"..., key: e.g. "heart_1_03", "bark_first_cast_1".
static func say(unit_id: StringName, key: String) -> bool:
	var a := get_director()
	return a != null and a.voice(unit_id, key)


# ---------------------------------------------------------------- setup

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 1
	_ensure_buses()
	_load_list()
	_sting = _player(BUS_MUSIC)
	_voice = _player(BUS_VOICE)
	for i: int in SFX_VOICES:
		_sfx.append(_player(BUS_SFX))
	var tree := get_tree()
	tree.node_added.connect(_on_node_added)
	if tree.has_signal(&"scene_changed"):
		tree.scene_changed.connect(_on_scene_changed)
	_on_scene_changed.call_deferred()


## Makes the Music, SFX and Voice buses (sent to Master) when the project has none. Game.apply_settings()
## sets their volumes.
static func _ensure_buses() -> void:
	for bus: StringName in [BUS_MUSIC, BUS_SFX, BUS_VOICE]:
		if AudioServer.get_bus_index(bus) >= 0:
			continue
		AudioServer.add_bus()
		var i: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus)
		AudioServer.set_bus_send(i, &"Master")


func _load_list() -> void:
	var f := FileAccess.open(LIST, FileAccess.READ)
	if f == null:
		push_warning("Audio: no sound list at %s" % LIST)
		return
	var data: Variant = JSON.parse_string(f.get_as_text())
	if data is Dictionary and (data as Dictionary).get("sounds") is Dictionary:
		for id: String in (data["sounds"] as Dictionary):
			sounds[StringName(id)] = data["sounds"][id]


func _player(bus: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


# ---------------------------------------------------------------- files

## The file used for an id: the real sound if it's there, else the placeholder. "" when neither is.
func path_for(id: StringName) -> String:
	var info: Dictionary = sounds.get(id, {})
	var dir: String = String(KIND_DIRS.get(String(info.get("kind", "sfx")), "sfx"))
	for ext: String in ["ogg", "wav"]:
		var p: String = "res://audio/%s/%s.%s" % [dir, id, ext]
		if ResourceLoader.exists(p):
			return p
	var ph: String = PLACEHOLDER_DIR + String(id) + ".ogg"
	return ph if ResourceLoader.exists(ph) else ""


## True when the id still uses its placeholder.
func is_placeholder(id: StringName) -> bool:
	return path_for(id).begins_with(PLACEHOLDER_DIR)


func stream(id: StringName) -> AudioStream:
	if _streams.has(id):
		return _streams[id]
	var p: String = path_for(id)
	var s: AudioStream = load(p) as AudioStream if p != "" else null
	if s != null and String((sounds.get(id, {}) as Dictionary).get("kind", "")) in ["music", "ambience"]:
		_set_loop(s)
	_streams[id] = s
	return s


static func _set_loop(s: AudioStream) -> void:
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = true
	elif s is AudioStreamWAV:
		var w := s as AudioStreamWAV
		if w.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(w.get_length() * w.mix_rate)


func db_for(id: StringName) -> float:
	return float((sounds.get(id, {}) as Dictionary).get("db", 0.0))


# ---------------------------------------------------------------- music and ambience

## The layers of a theme, by sound id.
static func theme_layers(theme: StringName) -> Array[StringName]:
	match theme:
		&"day":
			return [&"music_day"]
		&"night":
			return [&"music_night_calm", &"music_night_tense"]
		&"boss":
			return [&"music_boss"]
	return []


## Fades to a theme (&"day", &"night", &"boss", or &"" for silence). Same theme: nothing changes.
func set_music(theme: StringName) -> void:
	if theme == music_now:
		return
	var old: StringName = music_now
	music_now = theme
	if _theme.has(old):
		for p: AudioStreamPlayer in _theme[old]:
			_fade(p, SILENT_DB, MUSIC_FADE, true)
	if theme == &"":
		return
	var layers: Array[StringName] = theme_layers(theme)
	var players: Array = _theme.get(theme, [])
	if players.is_empty():
		for id: StringName in layers:
			var p := _player(BUS_MUSIC)
			p.stream = stream(id)
			p.name = "Music_" + String(id)
			players.append(p)
		_theme[theme] = players
	for i: int in players.size():
		var p: AudioStreamPlayer = players[i]
		if p.stream == null:
			continue
		p.volume_db = SILENT_DB
		if not p.playing:
			p.play()
		_fade(p, _layer_db(theme, i), MUSIC_FADE)


## Calm (0) to tense (1): the night theme's tense layer fades in or out.
func set_tension(t: float, fade: float = TENSION_FADE) -> void:
	tension = clampf(t, 0.0, 1.0)
	var players: Array = _theme.get(&"night", [])
	if music_now == &"night" and players.size() > 1:
		_fade(players[1], _layer_db(&"night", 1), fade)


func _layer_db(theme: StringName, layer: int) -> float:
	var ids: Array[StringName] = theme_layers(theme)
	var base: float = db_for(ids[layer]) + _duck_db
	if theme == &"night" and layer == 1:
		return lerpf(SILENT_DB, base, tension) if tension < 1.0 else base
	return base


## Dawn or night ambience (sound id), or &"" for none.
func set_ambience(id: StringName) -> void:
	if id == ambience_now:
		return
	if _amb.has(ambience_now):
		_fade(_amb[ambience_now], SILENT_DB, MUSIC_FADE, true)
	ambience_now = id
	if id == &"":
		return
	var p: AudioStreamPlayer = _amb.get(id)
	if p == null:
		p = _player(BUS_MUSIC)
		p.name = "Ambience_" + String(id)
		p.stream = stream(id)
		_amb[id] = p
	if p.stream == null:
		return
	p.volume_db = SILENT_DB
	if not p.playing:
		p.play()
	_fade(p, db_for(id), MUSIC_FADE)


func _fade(p: AudioStreamPlayer, to_db: float, seconds: float, stop_after: bool = false) -> void:
	var old: Tween = _tweens.get(p)
	if old != null and old.is_valid():
		old.kill()
	if not is_inside_tree():
		p.volume_db = to_db
		if stop_after:
			p.stop()
		return
	var tw := create_tween()
	tw.tween_property(p, "volume_db", to_db, seconds)
	if stop_after:
		tw.tween_callback(p.stop)
	_tweens[p] = tw


func _on_scene_changed() -> void:
	var scene: Node = get_tree().current_scene if is_inside_tree() else null
	if scene == null:
		return
	var mood: Variant = SCREEN_MOOD.get(scene.scene_file_path)
	if mood == null:
		return
	set_tension(0.0, 0.3)
	set_music(mood[0])
	set_ambience(mood[1])


# ---------------------------------------------------------------- stings, effects and voice

## Plays a sting or an effect. Unknown ids and missing files are skipped (with a warning for unknown ids).
func play(id: StringName) -> void:
	if not sounds.has(id):
		push_warning("Audio: unknown sound id %s" % id)
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	var gap: float = float(MIN_GAP.get(id, 0.0))
	if gap > 0.0 and now - float(_last_play.get(id, -100.0)) < gap:
		return
	_last_play[id] = now
	last_cue = id
	cue_count[id] = int(cue_count.get(id, 0)) + 1
	var s: AudioStream = stream(id)
	if s == null:
		return
	if String(sounds[id].get("kind", "")) == "sting":
		_sting.stream = s
		_sting.volume_db = db_for(id)
		_sting.play()
		duck(s.get_length())
		return
	var p: AudioStreamPlayer = _sfx[_sfx_next]
	_sfx_next = (_sfx_next + 1) % _sfx.size()
	p.stream = s
	p.volume_db = db_for(id)
	# a little pitch play on the busy ones, so twenty hits don't sound like one sample
	p.pitch_scale = _rng.randf_range(0.93, 1.07) if MIN_GAP.has(id) else 1.0
	p.play()


## Pushes the music down for `seconds` (a sting or a voiced line), then back up.
func duck(seconds: float) -> void:
	_duck_left = maxf(_duck_left, seconds)
	if _duck_db != DUCK_DB:
		_duck_db = DUCK_DB
		_refresh_music_levels(0.15)


func _process(delta: float) -> void:
	if _duck_left <= 0.0:
		return
	_duck_left -= delta
	if _duck_left <= 0.0:
		_duck_db = 0.0
		_refresh_music_levels(0.6)


func _refresh_music_levels(fade: float) -> void:
	var players: Array = _theme.get(music_now, [])
	for i: int in players.size():
		_fade(players[i], _layer_db(music_now, i), fade)


## The baked voice lines (audio/vo/vo_manifest.json from tools/voice/bake.py): "<speaker>/<key>" -> info.
func voice_lines() -> Dictionary:
	if _vo_loaded:
		return _vo
	_vo_loaded = true
	var f := FileAccess.open(VO_MANIFEST, FileAccess.READ)
	if f == null:
		return _vo
	var data: Variant = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		var lines: Variant = (data as Dictionary).get("lines", data)
		if lines is Dictionary:
			_vo = lines
	return _vo


## Voice file for a unit's line, or "" when it isn't baked.
func voice_path(unit_id: StringName, key: String) -> String:
	var speaker: String = String(SPEAKERS.get(unit_id, String(unit_id)))
	var p: String = VO_DIR + speaker + "/" + key + ".ogg"
	return p if ResourceLoader.exists(p) else ""


## Plays a unit's voiced line. False (and silent) when the line isn't baked yet.
func voice(unit_id: StringName, key: String) -> bool:
	var p: String = voice_path(unit_id, key)
	if p == "":
		return false
	var s := load(p) as AudioStream
	if s == null:
		return false
	_voice.stream = s
	_voice.play()
	duck(s.get_length())
	return true


func stop_voice() -> void:
	_voice.stop()


## True when any voiced line is baked (the Settings panel shows the Voice row only then).
func has_voice() -> bool:
	return DirAccess.dir_exists_absolute(VO_DIR) and not voice_lines().is_empty()


## Every button gets a soft click. Shop cards are left out (buying has its own coin sound).
func _on_node_added(n: Node) -> void:
	if n is BaseButton and not (n is ShopCard):
		(n as BaseButton).pressed.connect(_click)


func _click() -> void:
	play(&"ui_click")
