## Bond and hearts (GDD section 8) and the Hang Out rules (GDD section 6, Great Hall).
## Bond lives on the Profile (never lost). What a run adds is capped, so the run keeps its own count
## (RunState.bond_run) and the day's Hang Outs (RunState.hangout_day: unit id -> the night it was for).
class_name Bond
extends RefCounted

const HEROINES: Array[StringName] = [&"isolde", &"maren", &"greta", &"elodie", &"sera", &"wren", &"kes", &"astrid"]

## +1 bond for every fight won with the unit on the board when the fight starts.
const FIGHT_WIN: int = 1
## Hang Out in the Great Hall.
const HANG_OUT: int = 6
## At most this much bond per unit per run, from all sources.
const RUN_CAP: int = 40
## A heroine's bar: 5 hearts of 20.
const HEROINE_MAX: int = 100
const HEART_STEP: int = 20
const HEARTS: int = 5
## Any other unit: 2 steps of 10.
const OTHER_MAX: int = 20
const OTHER_STEP: int = 10
## Hang Out prices: the first one today, then every one after it.
const PRICE_FIRST: int = 3
const PRICE_MORE: int = 5
## Great Hall level that makes the first Hang Out each day free.
const FREE_HALL_LEVEL: int = 2

static var _fallback: Profile


## The profile in use (Game.profile), or a throwaway one when there is none (dev scenes).
static func profile() -> Profile:
	var p: Variant = Game.get("profile")
	if p is Profile:
		return p
	if _fallback == null:
		_fallback = Profile.new()
		_fallback.path = "user://profile_dev.json"
	return _fallback


static func is_heroine(id: StringName) -> bool:
	return HEROINES.has(id)


static func max_bond(id: StringName) -> int:
	return HEROINE_MAX if is_heroine(id) else OTHER_MAX


static func step(id: StringName) -> int:
	return HEART_STEP if is_heroine(id) else OTHER_STEP


static func bond_of(p: Profile, id: StringName) -> int:
	return int(p.bond.get(id, 0))


## Hearts (or steps, for other units) the bond has reached.
static func hearts_reached(id: StringName, bond: int) -> int:
	return mini(bond, max_bond(id)) / step(id)


static func hearts_seen(p: Profile, id: StringName) -> int:
	return int(p.hearts_seen.get(id, 0))


static func hearts_ready(p: Profile, id: StringName) -> int:
	return int(p.hearts_ready.get(id, 0))


## The heart that plays at her next Hang Out, or 0 when none is ready.
static func next_heart(p: Profile, id: StringName) -> int:
	if not is_heroine(id) or hearts_ready(p, id) <= 0:
		return 0
	return mini(hearts_seen(p, id) + 1, HEARTS)


## Bond this unit can still gain this run (no run: no run cap).
static func room_this_run(run: RunState, id: StringName) -> int:
	if run == null:
		return RUN_CAP
	return maxi(0, RUN_CAP - int(run.bond_run.get(id, 0)))


static func full_this_run(run: RunState, id: StringName) -> bool:
	return run != null and room_this_run(run, id) <= 0


## Adds bond (capped by the run and the bar). A heroine's heart reached here is ready for a Hang Out.
## Returns {"gained": int, "hearts": int (new hearts ready)}. Does not save.
static func add(p: Profile, run: RunState, id: StringName, amount: int) -> Dictionary:
	var before: int = bond_of(p, id)
	var gain: int = mini(amount, room_this_run(run, id))
	gain = clampi(gain, 0, maxi(0, max_bond(id) - before))
	if gain <= 0:
		return {"gained": 0, "hearts": 0}
	p.bond[id] = before + gain
	if run != null:
		run.bond_run[id] = int(run.bond_run.get(id, 0)) + gain
	var new_hearts: int = 0
	if is_heroine(id):
		new_hearts = hearts_reached(id, before + gain) - hearts_reached(id, before)
		if new_hearts > 0:
			p.hearts_ready[id] = hearts_ready(p, id) + new_hearts
	return {"gained": gain, "hearts": new_hearts}


## After a won fight: +1 bond for every unit that was on the board when it started (copies count once).
## Returns unit id -> {"gained", "hearts"} for the units that gained any. Saves the profile.
static func fight_won(p: Profile, run: RunState, ids: Array[StringName]) -> Dictionary:
	var out: Dictionary = {}
	for id: StringName in ids:
		if out.has(id):
			continue
		var r: Dictionary = add(p, run, id, FIGHT_WIN)
		if int(r["gained"]) > 0:
			out[id] = r
	if not out.is_empty():
		p.save()
		if run != null:
			run.changed.emit()   # the run save keeps the run's bond count
	return out


## Ids of the units on the board when a fight starts (what start_fight puts in the fight).
static func ids_on_board(setup: FightSetup) -> Array[StringName]:
	var ids: Array[StringName] = []
	for pl: UnitPlacement in setup.player:
		if not ids.has(pl.data.id):
			ids.append(pl.data.id)
	return ids


## Hang Outs done today.
static func hangouts_today(run: RunState) -> int:
	var n: int = 0
	for id: Variant in run.hangout_day:
		if int(run.hangout_day[id]) == run.night:
			n += 1
	return n


static func done_today(run: RunState, id: StringName) -> bool:
	return run != null and int(run.hangout_day.get(id, 0)) == run.night


## What the next Hang Out today costs: 3, then 5. Great Hall level 2 makes the first one free.
static func price(p: Profile, run: RunState) -> int:
	if run != null and hangouts_today(run) > 0:
		return PRICE_MORE
	if p.building_level(&"great_hall") >= FREE_HALL_LEVEL:
		return 0
	return PRICE_FIRST


## Why you can't Hang Out with her right now, or "" when you can.
static func blocked_reason(p: Profile, run: RunState, id: StringName) -> String:
	if run == null or run.is_over():
		return "You can Hang Out during a run, in the day."
	if done_today(run, id):
		return "You already spent today's evening with her."
	if run.gold < price(p, run):
		return "You need %d more gold." % (price(p, run) - run.gold)
	return ""


## Spends the evening with her: pays, marks today and gives +6 bond. Returns {"ok": bool, "why": String,
## "price": int, "heart": int (the ready heart this evening plays, 0 = a short evening), "gained": int,
## "hearts": int (new hearts ready from the bond)}. Saves the profile.
## The heart only counts as seen once its scene has played to the end: call heart_seen() then. Quitting
## during the scene keeps it ready. A heart the writer hasn't written yet stays ready too.
static func hang_out(p: Profile, run: RunState, id: StringName) -> Dictionary:
	var why: String = blocked_reason(p, run, id)
	if why != "":
		return {"ok": false, "why": why}
	var cost: int = price(p, run)
	if cost > 0:
		run.spend(cost)
	run.hangout_day[id] = run.night
	var heart: int = next_heart(p, id)
	if heart <= 0 and not is_heroine(id):
		heart = next_chat(p, id)
	var r: Dictionary = add(p, run, id, HANG_OUT)
	p.save()
	run.changed.emit()
	return {"ok": true, "why": "", "price": cost, "heart": heart, "gained": int(r["gained"]), "hearts": int(r["hearts"])}


## Heart n (or chat step n, for a unit who isn't a heroine) played to the end: it counts as seen. Saves.
static func heart_seen(p: Profile, id: StringName, n: int) -> void:
	if n <= hearts_seen(p, id):
		return
	if is_heroine(id):
		p.hearts_ready[id] = maxi(0, hearts_ready(p, id) - 1)
	p.hearts_seen[id] = n
	p.save()


## For a unit who isn't a heroine: the bond step whose chat plays at her next Hang Out, or 0. Only when
## the writer's unit_chats.json has that chat.
static func next_chat(p: Profile, id: StringName) -> int:
	if is_heroine(id):
		return 0
	var n: int = hearts_seen(p, id) + 1
	if hearts_reached(id, bond_of(p, id)) < n or StoryText.unit_chat(id, n).is_empty():
		return 0
	return n


## The line under her name on the Hang Out screen: only when it says something ("" for a plain short
## evening, so the list isn't the same words 8 times).
static func status_text(p: Profile, run: RunState, id: StringName) -> String:
	var h: int = next_heart(p, id)
	if done_today(run, id):
		return "Done today"
	if h > 0:
		return "Heart %d ready" % h if StoryText.has_heart(id, h) else "Heart %d coming soon" % h
	if next_chat(p, id) > 0:
		return "Chat ready"
	if full_this_run(run, id):
		return "Full for this run"
	return ""


## Heroines with a heart ready, in roster order.
static func ready_heroines(p: Profile) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in HEROINES:
		if next_heart(p, id) > 0:
			out.append(id)
	return out
