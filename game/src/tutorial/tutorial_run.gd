## The tutorial run (GDD section 7): a new player's first "New run". One night of 6 fights against wild
## animals, Isolde on the board for free, the shop sells only 1- and 2-cost units (Keep tier 1), no advisor
## pick (Isolde is the advisor), and each fight teaches one thing:
##   1 buy and place, 2 the bench, 3 a trait turning on, 4 three copies make a 2-star, 5 reroll and lock,
##   6 a small elite fight.
## The run ends after fight 6 (no day): Isolde's Heart 1 plays, then the run end screen and the build
## tutorial on the castle grounds (Tutorial). It pays no Renown and doesn't count as a run played.
## Headless like RunState; the night screen shows the lessons as tips (NightTips).
class_name TutorialRun
extends RunState

const FIGHTS: int = 6
## Units that can fight, by fight: room for Isolde and one more at first, then the board grows.
const TEAM: Array[int] = [2, 3, 3, 4, 4, 4]
## The lesson (tip id) each fight is about.
const LESSONS: Array[String] = ["shop", "bench", "traits", "combine", "reroll", "elite"]
## The first shop of fights 1 to 3. Fight 4 shows three copies of a unit you own; 5 and 6 roll as usual.
const SHOPS: Array[Array] = [
	[&"wren", &"tobin", &"lira", &"hilde", &"nell"],
	[&"tilly", &"lira", &"dario", &"tobin", &"wren"],
	[&"magda", &"hilde", &"elodie", &"nell", &"kes"],
]
const STAR_UP_FALLBACK: StringName = &"wren"

## The last fight is over: the run is done (not won, not lost).
var tutorial_over: bool = false


func _init(p_content: ContentSet, p_run_seed: int, _p_advisor: StringName = &"isolde", _p_difficulty: int = NORMAL) -> void:
	super(p_content, p_run_seed, &"isolde", NORMAL)


## A new tutorial run: the bare castle (only the Keep) and Isolde on the board, free.
static func make(p_content: ContentSet, p_run_seed: int) -> TutorialRun:
	var r := TutorialRun.new(p_content, p_run_seed)
	r.use_castle({&"keep": 1}, 1)
	var d: UnitData = p_content.unit_by_id(&"isolde")
	if d != null:
		r.pool.take(d)
		r.board[r.free_board_hex(d)] = OwnedUnit.new(d, 1, 0)
	return r


# ---------------------------------------------------------------- one night of 6

func fights_in_night(_n: int) -> int:
	return FIGHTS


func team_size() -> int:
	var f: int = night_state.fight if night_state != null else 1
	return TEAM[clampi(f, 1, FIGHTS) - 1]


func team_size_for(_n: int) -> int:
	return team_size()


## The lesson of a fight (1..6).
static func lesson(fight: int) -> String:
	return LESSONS[clampi(fight, 1, FIGHTS) - 1]


## The night's last fight is over: the run ends here, with no day.
func _end_night() -> void:
	_log_night_end()
	if night_state != null:
		night_state.return_shop()
	tutorial_over = true
	changed.emit()


func is_over() -> bool:
	return tutorial_over or super.is_over()


## The tutorial run pays no Renown (the build tutorial pays 40).
func renown_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	return rows


# ---------------------------------------------------------------- waves and shops

## Fight f's wild animals: a few Wolves and Boars, and the elite Bear in fight 6.
func wave(f: int) -> Array[UnitPlacement]:
	var list: Array[UnitPlacement] = []
	var boars: int = [0, 1, 1, 2, 2, 0][clampi(f, 1, FIGHTS) - 1]
	var wolves: int = [2, 1, 2, 1, 2, 2][clampi(f, 1, FIGHTS) - 1]
	if f >= FIGHTS:
		var bear := UnitPlacement.new(rc.elite_of(rc.bear), 1)
		bear.rule_x = 2
		list.append(bear)
	for i: int in boars:
		list.append(UnitPlacement.new(rc.boar, 1))
	for i: int in wolves:
		list.append(UnitPlacement.new(rc.wolf, 1))
	WaveBuilder._place(list, WaveBuilder.MELEE_ROWS)
	return list


## Fills the shop for the first roll of fights 1 to 4 (NightState._new_shop asks). Returns false to let the
## night roll it as usual.
func fill_shop(shop: Array[UnitData], fight: int, rolls: int) -> bool:
	if rolls != 0 or fight > 4:
		return false
	var ids: Array = SHOPS[fight - 1] if fight <= SHOPS.size() else _star_up_shop()
	for i: int in shop.size():
		var d: UnitData = content.unit_by_id(ids[i]) if i < ids.size() else null
		if d != null and pool.count(d) > 0:
			pool.take(d)
			shop[i] = d
		else:
			shop[i] = null
	return true


## Fight 4: three copies of the 1-cost unit you have most of (so buying them makes a 2-star), and two more.
func _star_up_shop() -> Array:
	var best: StringName = STAR_UP_FALLBACK
	var most: int = 0
	for o: OwnedUnit in all_units():
		if o.data.cost != 1 or o.star != 1:
			continue
		var n: int = _copies(o.data, 1).size()
		if n > most:
			most = n
			best = o.data.id
	var others: Array = []
	for id: StringName in [&"nell", &"tobin", &"lira", &"tilly", &"hilde"]:
		if id != best and others.size() < 2:
			others.append(id)
	return [best, best, best] + others


# ---------------------------------------------------------------- saving

func to_dict() -> Dictionary:
	var d: Dictionary = super.to_dict()
	d["tutorial"] = true
	d["tutorial_over"] = tutorial_over
	return d
