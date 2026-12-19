## Gear (GDD section 5, "Gear"): on nights 1, 3, 4, 6 and 8 the elite wears a piece from that night's
## enemy type and fights with it. Beat him and it's yours: "Who gets it?" puts it on one unit (or in the
## chest). Lose and a trader brings it to the gate at the next dawn: the Armory sells it back for 3 gold.
## Each unit wears one piece; pieces move freely in prep. Spare pieces wait in a 3-slot chest; a piece that
## finds the chest full melts down for 3 gold. Gear is on once the Armory is built (never in the
## tutorial or on night 0), or with the "gear in every run" test switch.
## A piece is a Dictionary {"id": StringName, "night": int} (the night it was taken). The state lives on
## RunState (gear_chest, gear_pending, gear_buyback, gear_mode) and OwnedUnit (gear, gear_night).
class_name CastleGear
extends RefCounted

## The nights whose elite wears a piece (boons come after nights 2, 5 and 7).
const CARRIER_NIGHTS: Array[int] = [1, 3, 4, 6, 8]
const CHEST_SLOTS: int = 3
## Buying back a lost piece and melting a spare one: both 3 gold, the elite gold those nights don't pay.
const BUY_BACK_PRICE: int = 3
const MELT_GOLD: int = 3
## The elite's wave budget on a carrier night (per mille; normal elites x1.15).
const CARRIER_BUDGET_PM: int = 1110
## RunState.gear_mode: by the Armory, always on (the test switch), always off (the balance tests).
const AUTO: int = 0
const FORCED_ON: int = 1
const FORCED_OFF: int = -1


static func data(id: StringName) -> GearData:
	return GearSet.find(id)


## Is gear on in this run?
static func on(run: RunState) -> bool:
	if run == null or run is TutorialRun or run.gear_mode == FORCED_OFF:
		return false
	return run.gear_mode == FORCED_ON or run.building_level(&"armory") >= 1


## Does night n's elite wear a piece?
static func carrier_night(run: RunState, n: int) -> bool:
	return n > 0 and CARRIER_NIGHTS.has(n) and on(run)


## The piece night n's elite wears, or null: one of tonight's enemy type's pieces, picked by the seed.
static func elite_piece(run: RunState, n: int) -> GearData:
	if not carrier_night(run, n):
		return null
	if run.gear_test_piece != &"":
		return data(run.gear_test_piece)
	var et: EnemyTypeData = run.enemy_type_for(n)
	var pieces: Array[GearData] = GearSet.default().for_type(et.id if et != null else &"")
	if pieces.is_empty():
		return null
	var rng: Pcg32 = RngStreams.make(run.run_seed, RngStreams.Stream.GEAR, n, 0)
	return pieces[rng.bounded(pieces.size())]


## Is the fight being prepped the one with the carrier elite?
static func carrier_fight(ns: NightState) -> bool:
	return ns.is_elite_fight() and not ns.final_stand and carrier_night(ns.run, ns.run.night)


## "Brute" for the Brutes: the enemy type a piece comes from, one of them.
static func type_one(g: GearData) -> String:
	var name: String = String(g.enemy_type).capitalize()
	return name.substr(0, name.length() - 1) if name.ends_with("s") else name


## Where a piece came from: "Taken from a Brute elite, night 3."
static func origin_line(g: GearData, night: int) -> String:
	var who: String = type_one(g)
	var a: String = "an" if "AEIOU".contains(who.substr(0, 1)) else "a"
	if night > 0:
		return "Taken from %s %s elite, night %d." % [a, who, night]
	return "Taken from %s %s elite." % [a, who]


## The piece's name without who it came from: "chain" for the Brute's chain.
static func short_name(g: GearData) -> String:
	var i: int = g.display_name.find("'s ")
	return g.display_name.substr(i + 3) if i >= 0 else g.display_name


## "a Brute's chain", "an Ambusher's grapple".
static func a_name(g: GearData) -> String:
	return ("an %s" if "AEIOU".contains(g.display_name.substr(0, 1)) else "a %s") % g.display_name


static func piece(id: StringName, night: int) -> Dictionary:
	return {"id": id, "night": night}


static func worn(o: OwnedUnit) -> Dictionary:
	return piece(o.gear, o.gear_night) if o != null and o.gear != &"" else {}


static func chest_full(run: RunState) -> bool:
	return run.gear_chest.size() >= CHEST_SLOTS


## Does this piece suit this unit's role (the Suits column)?
static func suits(g: GearData, d: UnitData) -> bool:
	return g != null and d != null and g.suits_role(d.role)


# ---------------------------------------------------------------- won, lost, bought back

## The elite fight's end on a carrier night: a win makes the piece wait for "Who gets it?"; a loss sends
## it to the trader for the next dawn. Returns the piece's id.
static func elite_fought(run: RunState, won: bool) -> StringName:
	var g: GearData = elite_piece(run, run.night)
	if g == null:
		return &""
	if won:
		_add_pending(run, piece(g.id, run.night))
	else:
		run.gear_buyback = piece(g.id, run.night)
	return g.id


## A piece waiting for "Who gets it?". One waiting from before goes into the chest (or melts) first.
static func _add_pending(run: RunState, p: Dictionary) -> void:
	if not run.gear_pending.is_empty():
		stash(run, run.gear_pending)
	run.gear_pending = p


## The piece the trader brings today, or {} (only on the dawn after a lost carrier fight).
static func buyback(run: RunState) -> Dictionary:
	if run.gear_buyback.is_empty() or not run.is_day() or int(run.gear_buyback.get("night", -9)) != run.night - 1:
		return {}
	return run.gear_buyback


## The Armory's buy-back (CastleBuys "buy_back"): the piece waits for "Who gets it?" in the next prep.
static func buy_back(run: RunState) -> bool:
	var p: Dictionary = buyback(run)
	if p.is_empty():
		return false
	run.gear_buyback = {}
	_add_pending(run, p)
	return true


# ---------------------------------------------------------------- moving pieces

## Puts a piece in the chest, or melts it for 3 gold when the chest is full. True when it went in the chest.
static func stash(run: RunState, p: Dictionary) -> bool:
	if p.is_empty():
		return false
	if not chest_full(run):
		run.gear_chest.append(p)
		return true
	melt(run)
	return false


static func melt(run: RunState) -> void:
	run.gold += MELT_GOLD
	run.ledger["spent"] = int(run.ledger.get("spent", 0)) - MELT_GOLD


## Puts a piece on a unit; returns the piece she wore before ({} = none).
static func put_on(o: OwnedUnit, p: Dictionary) -> Dictionary:
	var old: Dictionary = worn(o)
	o.gear = p["id"]
	o.gear_night = int(p.get("night", 0))
	return old


static func strip(o: OwnedUnit) -> Dictionary:
	var old: Dictionary = worn(o)
	o.gear = &""
	o.gear_night = 0
	return old


## "Who gets it?": the waiting piece goes on a unit. What she wore goes into the chest; with the chest
## full it becomes the waiting piece instead, so you choose again. True when nothing waits any more.
static func give_pending(run: RunState, o: OwnedUnit) -> bool:
	if run.gear_pending.is_empty() or o == null:
		return run.gear_pending.is_empty()
	var old: Dictionary = put_on(o, run.gear_pending)
	run.gear_pending = {}
	if not old.is_empty():
		if chest_full(run):
			run.gear_pending = old
		else:
			run.gear_chest.append(old)
	run.changed.emit()
	return run.gear_pending.is_empty()


## "Put it in the chest" (false when it's full).
static func pending_to_chest(run: RunState) -> bool:
	if run.gear_pending.is_empty() or chest_full(run):
		return false
	run.gear_chest.append(run.gear_pending)
	run.gear_pending = {}
	run.changed.emit()
	return true


## "Melt it down: +3 gold".
static func melt_pending(run: RunState) -> bool:
	if run.gear_pending.is_empty():
		return false
	run.gear_pending = {}
	melt(run)
	run.changed.emit()
	return true


## A unit leaves your army (sold, or no room after a Battle plan): its piece goes to the chest, or melts.
static func take_off(run: RunState, o: OwnedUnit) -> void:
	if o != null and o.gear != &"":
		stash(run, strip(o))


## Copies join in a combine: the kept unit keeps its piece (or takes the other copy's); a second piece
## goes to the chest, or melts.
static func merge(run: RunState, keep: OwnedUnit, other: OwnedUnit) -> void:
	if other == null or other.gear == &"":
		return
	var p: Dictionary = strip(other)
	if keep.gear == &"":
		put_on(keep, p)
	else:
		stash(run, p)


## Every piece you own: [{"gear": GearData, "chest": index or -1, "zone": NightState.Zone or -1,
## "index": int, "unit": OwnedUnit or null, "night": int}], the chest first, then what your units wear
## (board by hex, then bench).
static func owned(run: RunState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in run.gear_chest.size():
		var g: GearData = data(run.gear_chest[i]["id"])
		if g != null:
			out.append({"gear": g, "chest": i, "zone": -1, "index": -1, "unit": null, "night": int(run.gear_chest[i].get("night", 0))})
	var hexes: Array = run.board.keys()
	hexes.sort()
	for h: int in hexes:
		var o: OwnedUnit = run.board[h]
		if o.gear != &"" and data(o.gear) != null:
			out.append({"gear": data(o.gear), "chest": -1, "zone": NightState.Zone.BOARD, "index": h, "unit": o, "night": o.gear_night})
	for i: int in run.bench.size():
		var o: OwnedUnit = run.bench[i]
		if o != null and o.gear != &"" and data(o.gear) != null:
			out.append({"gear": data(o.gear), "chest": -1, "zone": NightState.Zone.BENCH, "index": i, "unit": o, "night": o.gear_night})
	return out


## Before a fight: the unit's piece goes onto its placement.
static func apply(p: UnitPlacement, o: OwnedUnit) -> void:
	var g: GearData = data(o.gear)
	if g != null:
		g.apply(p)


# ---------------------------------------------------------------- save / load

static func save_out(run: RunState) -> Dictionary:
	var c: Array = []
	for p: Dictionary in run.gear_chest:
		c.append(_piece_out(p))
	return {"chest": c, "pending": _piece_out(run.gear_pending), "buyback": _piece_out(run.gear_buyback),
			"mode": run.gear_mode}


static func save_in(run: RunState, v: Variant) -> void:
	run.gear_chest = []
	run.gear_pending = {}
	run.gear_buyback = {}
	if not (v is Dictionary):
		return
	var d: Dictionary = v
	for p: Variant in d.get("chest", []):
		var pc: Dictionary = _piece_in(p)
		if not pc.is_empty() and run.gear_chest.size() < CHEST_SLOTS:
			run.gear_chest.append(pc)
	run.gear_pending = _piece_in(d.get("pending", null))
	run.gear_buyback = _piece_in(d.get("buyback", null))
	run.gear_mode = clampi(int(d.get("mode", AUTO)), FORCED_OFF, FORCED_ON)


static func _piece_out(p: Dictionary) -> Variant:
	if p.is_empty():
		return null
	return {"id": String(p["id"]), "night": int(p.get("night", 0))}


static func _piece_in(v: Variant) -> Dictionary:
	if not (v is Dictionary):
		return {}
	var id := StringName(str((v as Dictionary).get("id", "")))
	if data(id) == null:
		return {}
	return piece(id, int((v as Dictionary).get("night", 0)))
