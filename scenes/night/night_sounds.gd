## Sound for the night screen: music per phase, the night ambience, shop and bench clicks, fight hits.
##
## It only watches: each frame it compares the night (gold, units, shop, level, mode) and the fight's
## event list with what it saw last frame, and plays the matching sound. So night_screen.gd needs one
## line to add it, and the night/combat code stays free of audio (GDD §8b: the sim never plays sound).
##
## Editor wiring: none. NightScreen adds it in _ready: add_child(NightSounds.new(self)).
class_name NightSounds
extends Node

## Every sound id this file plays (a test checks each one is in audio/audio_manifest.json).
const USES: Array[String] = ["night_prep", "fight", "boss", "night_card", "fight_start", "win", "lose", "gold",
	"level_up", "night_won", "night_lost", "amb_night", "ui_error", "combine_2", "combine_3", "buy", "sell",
	"lock", "unlock", "reroll", "pick_up", "place", "arrow_shot", "magic_shot", "swing", "hit_heavy",
	"hit_sword", "heal", "cast", "shield", "death_ally", "death_enemy"]
## A hit this big (or more) uses the heavy hit sound.
const BIG_HIT: int = 150

var screen: NightScreen

var _mode: int = -1
var _prep: PrepBoard
var _gold: int = 0
var _level: int = 0
var _locked: bool = false
var _shop_sig: String = ""
var _units: Dictionary[int, Vector2i] = {}   # uid -> (star, where: 0 bench / 1 board)
var _spots: Dictionary[int, int] = {}        # uid -> slot or hex
var _held: int = -1
var _sim: CombatSim
var _ev_seen: int = 0
var _results: int = 0


func _init(p_screen: NightScreen = null) -> void:
	screen = p_screen
	name = "NightSounds"


func _ready() -> void:
	Audio.ambience("amb_night")
	_snapshot()


func _process(_delta: float) -> void:
	if screen == null or screen.state == null:
		return
	_watch_mode()
	_watch_prep_board()
	if screen.mode == NightScreen.Mode.PREP:
		_watch_shop_and_units()
	else:
		_snapshot()
	if screen.mode == NightScreen.Mode.FIGHT:
		_watch_fight()


# ================================================================ phases and music

func _watch_mode() -> void:
	var m: int = screen.mode
	if m == _mode:
		return
	var before: int = _mode
	_mode = m
	match m:
		NightScreen.Mode.NIGHT_CARD:
			Audio.music("night_prep")
			Audio.play("night_card")
		NightScreen.Mode.PREP:
			Audio.music("night_prep")
		NightScreen.Mode.FIGHT:
			Audio.music("boss" if screen.state.is_big_fight() else "fight", 0.4)
			Audio.play("fight_start")
			_sim = null
		NightScreen.Mode.RESULT:
			var r: FightResult = screen.state.last_result
			Audio.music("night_prep", 2.5)
			if r != null:
				Audio.play("win" if r.won() else "lose")
				if r.won() and screen.state.last_gold_gain > 0:
					Audio.play("gold")
		NightScreen.Mode.MIDNIGHT:
			Audio.play("level_up")
		NightScreen.Mode.NIGHT_END:
			Audio.music("", 1.5)
			Audio.play("night_lost" if screen.state.castle.is_fallen() else "night_won")
	if before == -1 and m == NightScreen.Mode.PREP:
		Audio.music("night_prep", 0.5)


# ================================================================ prep: shop, bench, board

## The PrepBoard is new for each night: listen to its "changed" for failed presses (error buzz).
func _watch_prep_board() -> void:
	if screen.prep == _prep:
		return
	_prep = screen.prep
	if _prep != null:
		_prep.changed.connect(_on_prep_changed)


func _on_prep_changed() -> void:
	if _prep != null and _prep.last_message != "" and screen.mode == NightScreen.Mode.PREP:
		Audio.play("ui_error")


func _watch_shop_and_units() -> void:
	var st: NightState = screen.state
	var units: Dictionary[int, Vector2i] = {}
	var spots: Dictionary[int, int] = {}
	for i: int in st.bench.size():
		var u: OwnedUnit = st.bench[i]
		if u != null:
			units[u.uid] = Vector2i(u.star, 0)
			spots[u.uid] = i
	for h: int in st.board:
		var b: OwnedUnit = st.board[h]
		units[b.uid] = Vector2i(b.star, 1)
		spots[b.uid] = h
	var shop_sig: String = _shop_text(st)
	var held: int = screen.prep.held.uid if screen.prep != null and screen.prep.held != null else -1

	var sound: String = ""
	var best_star: int = 1
	for uid: int in units:
		if not _units.has(uid) or units[uid].x > _units[uid].x:
			best_star = maxi(best_star, units[uid].x)
	var gained: Array[int] = []
	for uid: int in units:
		if not _units.has(uid):
			gained.append(uid)
	var lost: int = 0
	for uid: int in _units:
		if not units.has(uid):
			lost += 1
	if best_star >= 3:
		sound = "combine_3"
	elif best_star == 2:
		sound = "combine_2"
	elif st.level() > _level:
		sound = "level_up"
	elif not gained.is_empty() and st.gold < _gold:
		sound = "buy"
	elif lost > 0 and st.gold > _gold:
		sound = "sell"
	elif st.shop_locked != _locked:
		sound = "lock" if st.shop_locked else "unlock"
	elif shop_sig != _shop_sig and st.gold <= _gold and gained.is_empty():
		sound = "reroll"
	elif held != _held:
		sound = "pick_up" if held >= 0 else "place"
	elif _moved(units, spots):
		sound = "place"
	if sound != "":
		# Buying the third copy plays the combine sound, not the coin.
		if sound == "buy" and best_star > 1:
			sound = "combine_%d" % best_star
		Audio.play(sound)
	_units = units
	_spots = spots
	_gold = st.gold
	_level = st.level()
	_locked = st.shop_locked
	_shop_sig = shop_sig
	_held = held


func _moved(units: Dictionary[int, Vector2i], spots: Dictionary[int, int]) -> bool:
	for uid: int in units:
		if _units.has(uid) and (_units[uid].y != units[uid].y or _spots.get(uid, -1) != spots[uid]):
			return true
	return false


func _shop_text(st: NightState) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for d: UnitData in st.shop:
		parts.append(String(d.id) if d != null else "-")
	return ",".join(parts)


## Outside prep the state can change in big jumps (a new night, a loaded save): just remember it.
func _snapshot() -> void:
	if screen == null or screen.state == null:
		return
	var st: NightState = screen.state
	_units.clear()
	_spots.clear()
	for i: int in st.bench.size():
		var u: OwnedUnit = st.bench[i]
		if u != null:
			_units[u.uid] = Vector2i(u.star, 0)
			_spots[u.uid] = i
	for h: int in st.board:
		_units[st.board[h].uid] = Vector2i(st.board[h].star, 1)
		_spots[st.board[h].uid] = h
	_gold = st.gold
	_level = st.level()
	_locked = st.shop_locked
	_shop_sig = _shop_text(st)
	_held = -1


# ================================================================ fight

func _watch_fight() -> void:
	var s: CombatSim = screen.sim
	if s == null:
		return
	if s != _sim:
		_sim = s
		_ev_seen = 0
	var ev: PackedInt32Array = s.events
	var i: int = _ev_seen
	while i + 4 < ev.size():
		var type: int = ev[i + 1]
		var a: int = ev[i + 2]
		var b: int = ev[i + 3]
		match type:
			CombatSim.Ev.ATTACK:
				var src: CombatUnit = s.units[a]
				if src.is_ranged:
					Audio.play("arrow_shot" if src.data.role == UnitData.Role.ARCHER else "magic_shot")
				else:
					Audio.play("swing")
			CombatSim.Ev.DAMAGE:
				if b > 0:
					Audio.play("hit_heavy" if b >= BIG_HIT else "hit_sword")
			CombatSim.Ev.HEAL:
				if b > 0:
					Audio.play("heal")
			CombatSim.Ev.CAST:
				Audio.play("cast")
			CombatSim.Ev.SHIELD:
				Audio.play("shield")
			CombatSim.Ev.DEATH:
				Audio.play("death_ally" if s.units[a].side == CombatUnit.Team.PLAYER else "death_enemy")
		i += 5
	_ev_seen = i
