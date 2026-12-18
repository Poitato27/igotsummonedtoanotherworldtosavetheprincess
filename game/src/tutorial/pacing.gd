## New things a little at a time (GDD section 2 rule 11, section 7). For a guided player (Profile.guided) the
## building buys open one by one: Upgrade Keep is always open, the build tutorial opens Savings and Drill,
## and after that each day of a run (each visit to the castle) opens at most one more, and a run opens at
## most two. Buys that aren't open yet show as "Opens later" on the castle grounds and stay off the day
## screen's Ready to buy. Players from before the tutorial and profiles made in code have everything open.
## Buildings you build with Renown are your own pick, so their buys come first in the line.
class_name Pacing
extends RefCounted

## Open from the start.
const ALWAYS: Array[String] = ["upgrade_keep"]
## Taught by the build tutorial (the Bank and the Training Field).
const TAUGHT: Array[String] = ["savings", "drill"]
const PER_RUN: int = 2


static func active(p: Profile) -> bool:
	return p != null and p.guided


static func is_open(p: Profile, id: StringName) -> bool:
	return not active(p) or ALWAYS.has(String(id)) or p.buys_open.has(String(id))


## The build tutorial is done: what it taught is open.
static func open_taught(p: Profile) -> void:
	for id: String in TAUGHT:
		if not p.buys_open.has(id):
			p.buys_open.append(id)


## Buys this run's castle has that aren't open yet, in the order they open: buildings you built with Renown
## first, then the free ones, each in the castle's order.
static func waiting(p: Profile, run: RunState) -> Array[String]:
	var mine: Array[String] = []
	var free: Array[String] = []
	for b: BuildingData in Castle.all():
		var lvl: int = run.building_level(b.id)
		if lvl <= 0:
			continue
		for bd: BuyData in b.buys:
			var id := String(bd.id)
			if bd.level_needed > lvl or is_open(p, bd.id) or mine.has(id) or free.has(id):
				continue
			(free if b.free else mine).append(id)
	return mine + free


## Today's visit to the castle (the day screen calls it): opens the next waiting buy when this run still
## may (one a day, two a run). Returns the id opened today ("" for none), the same id again on a second
## call the same day. Saves the profile.
static func visit_day(p: Profile, run: RunState) -> String:
	if not active(p) or run == null or run is TutorialRun or not run.is_day():
		return ""
	var key: String = str(run.run_seed)
	if str(p.pace.get("run", "")) != key:
		p.pace = {"run": key, "count": 0, "night": 0, "id": ""}
	if int(p.pace.get("night", 0)) == run.night:
		return str(p.pace.get("id", ""))
	p.pace["night"] = run.night
	p.pace["id"] = ""
	if int(p.pace.get("count", 0)) < PER_RUN:
		var next: Array[String] = waiting(p, run)
		if not next.is_empty():
			p.buys_open.append(next[0])
			p.pace["count"] = int(p.pace.get("count", 0)) + 1
			p.pace["id"] = next[0]
	p.save()
	return str(p.pace["id"])
