## Castle gear (GDD section 5, "Castle gear"): winning a normal night's elite fight offers 1 of 3 pieces.
## The piece goes into the gear tray; in prep you put it on one unit (one piece per unit). Selling the
## unit, or a combine that leaves a copy's piece over, puts the piece back in the tray.
## The tray and the open offer live on RunState (gear_tray, gear_offer); each unit's piece on OwnedUnit.gear.
class_name CastleGear
extends RefCounted

const OFFER_SIZE: int = 3


static func data(id: StringName) -> GearData:
	return GearSet.find(id)


## Does winning this fight offer gear? The elite fight of a normal night (not night 0, not the tutorial).
static func elite_gives_gear(ns: NightState) -> bool:
	return ns.run.night > 0 and ns.is_elite_fight() and not ns.final_stand and not (ns.run is TutorialRun)


## 3 different pieces for the elite fight of night n: same seed and night, same 3.
static func choices(run: RunState, n: int) -> Array[StringName]:
	var ids: Array[StringName] = []
	for g: GearData in GearSet.default().gear:
		ids.append(g.id)
	var rng: Pcg32 = RngStreams.make(run.run_seed, RngStreams.Stream.GEAR, n, 5)
	var out: Array[StringName] = []
	while out.size() < OFFER_SIZE and not ids.is_empty():
		out.append(ids.pop_at(rng.bounded(ids.size())))
	return out


## Opens the offer for tonight's elite win. An offer still open from before is not lost: its first piece
## goes into the tray.
static func offer(run: RunState) -> void:
	if not run.gear_offer.is_empty():
		run.gear_tray.append(run.gear_offer[0])
	run.gear_offer = choices(run, run.night)


static func offer_list(run: RunState) -> Array[GearData]:
	var out: Array[GearData] = []
	for id: StringName in run.gear_offer:
		var g: GearData = data(id)
		if g != null:
			out.append(g)
	return out


## Takes one piece of the open offer into the tray.
static func pick(run: RunState, id: StringName) -> bool:
	if not run.gear_offer.has(id):
		return false
	run.gear_tray.append(id)
	run.gear_offer.clear()
	run.changed.emit()
	return true


## A unit leaves your army (sold): its piece goes back to the tray.
static func take_off(run: RunState, o: OwnedUnit) -> void:
	if o != null and o.gear != &"":
		run.gear_tray.append(o.gear)
		o.gear = &""


## Copies join in a combine: the kept unit keeps its piece (or takes the first copy's), the rest go to
## the tray.
static func merge(run: RunState, keep: OwnedUnit, other: OwnedUnit) -> void:
	if other == null or other.gear == &"":
		return
	if keep.gear == &"":
		keep.gear = other.gear
	else:
		run.gear_tray.append(other.gear)
	other.gear = &""


## Every piece you own: [{"gear": GearData, "tray": index or -1, "zone": NightState.Zone, "index": int,
## "unit": OwnedUnit or null}], the tray first, then what your units wear (board by hex, then bench).
static func owned(run: RunState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in run.gear_tray.size():
		var g: GearData = data(run.gear_tray[i])
		if g != null:
			out.append({"gear": g, "tray": i, "zone": -1, "index": -1, "unit": null})
	var hexes: Array = run.board.keys()
	hexes.sort()
	for h: int in hexes:
		var o: OwnedUnit = run.board[h]
		if o.gear != &"" and data(o.gear) != null:
			out.append({"gear": data(o.gear), "tray": -1, "zone": NightState.Zone.BOARD, "index": h, "unit": o})
	for i: int in run.bench.size():
		var o: OwnedUnit = run.bench[i]
		if o != null and o.gear != &"" and data(o.gear) != null:
			out.append({"gear": data(o.gear), "tray": -1, "zone": NightState.Zone.BENCH, "index": i, "unit": o})
	return out


## Before a fight: the unit's piece goes onto its placement.
static func apply(p: UnitPlacement, o: OwnedUnit) -> void:
	var g: GearData = data(o.gear)
	if g != null:
		g.apply(p)


# ---------------------------------------------------------------- save / load

static func tray_out(run: RunState) -> Dictionary:
	var t: Array = []
	for id: StringName in run.gear_tray:
		t.append(String(id))
	var o: Array = []
	for id: StringName in run.gear_offer:
		o.append(String(id))
	return {"tray": t, "offer": o}


static func tray_in(run: RunState, v: Variant) -> void:
	run.gear_tray = []
	run.gear_offer = []
	if not (v is Dictionary):
		return
	for id: Variant in (v as Dictionary).get("tray", []):
		if data(StringName(str(id))) != null:
			run.gear_tray.append(StringName(str(id)))
	for id: Variant in (v as Dictionary).get("offer", []):
		if data(StringName(str(id))) != null:
			run.gear_offer.append(StringName(str(id)))
