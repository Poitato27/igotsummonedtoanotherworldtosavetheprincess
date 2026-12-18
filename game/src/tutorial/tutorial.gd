## A new player's first hour (GDD section 7): the tutorial run, then the build tutorial on the castle grounds.
##   1. The first "New run" of a new player (Profile.guided) offers the tutorial run, with "Skip tutorial" as
##      the small second choice. The arrival scene plays first, then TutorialRun's 6 fights.
##   2. After fight 6 Isolde's Heart 1 plays (data/text/hearts.json), then the run end screen, and
##      Profile.tutorial_done is set. It doesn't count as a run played and pays no Renown.
##   3. The castle grounds open bare (only the Keep). You build the Barracks, the Bank and the Training Field
##      for free, one by one, with a tip each. The last one pays 40 Renown once and sets Profile.castle_built.
##   4. Run 1 is the real game. Skipping builds the three buildings and pays the 40 Renown at once.
## Players from before the tutorial (runs played) never see it.
## These are the rules (headless); TutorialFlow moves between the screens.
class_name Tutorial
extends RefCounted

## The free buildings, in the order you build them.
const BUILD_ORDER: Array[StringName] = [&"barracks", &"bank", &"training_field"]
## Renown for the build tutorial (GDD section 4, "Renown"), once.
const BUILD_RENOWN: int = 40
const ADVISOR: StringName = &"isolde"


# ---------------------------------------------------------------- where the player is

## The next "New run" is the tutorial run.
static func needed(p: Profile) -> bool:
	return p != null and p.guided and not p.tutorial_done and p.runs_played == 0


## The build tutorial is still to do (the castle is bare).
static func building(p: Profile) -> bool:
	return p != null and not p.castle_built


## The free building to build next, or &"" when they all stand.
static func next_build(p: Profile) -> StringName:
	for id: StringName in BUILD_ORDER:
		if p.building_level(id) <= 0:
			return id
	return &""


## Why a building can't be built yet during the build tutorial ("" when it can, or when the tutorial is done).
static func build_why_not(p: Profile, id: StringName) -> String:
	if p == null or p.castle_built:
		return ""
	var nb: StringName = next_build(p)
	if id == nb:
		return ""
	if nb == &"":
		return ""
	var b: BuildingData = Castle.by_id(nb)
	return Tips.line("build_first", {"name": b.display_name if b != null else String(nb)})


## Builds one of the three (in order) for free. The last one finishes the build tutorial. Saves.
static func build(p: Profile, id: StringName) -> bool:
	if not building(p) or id != next_build(p):
		return false
	if not Castle.raise(p, id):
		return false
	if next_build(p) == &"":
		finish_build(p)
	return true


## The build tutorial is done: the castle stands, +40 Renown once, and the buys it taught are open.
static func finish_build(p: Profile) -> void:
	if p.castle_built:
		return
	for id: StringName in BUILD_ORDER:
		p.buildings[id] = maxi(1, p.building_level(id))
	p.castle_built = true
	p.renown += BUILD_RENOWN
	Pacing.open_taught(p)
	p.save()
	for id: String in Pacing.TAUGHT:
		Tips.mark("buy_" + id)


## "Skip tutorial": the tutorial run and the build tutorial are done at once.
static func skip(p: Profile) -> void:
	p.tutorial_done = true
	p.save()
	finish_build(p)
	Tips.mark("build_start")
	for id: StringName in BUILD_ORDER:
		Tips.mark("build_" + String(id))


## The tutorial run ended (Game pays it instead of Profile.add_run): no Renown, no run played.
static func pay(p: Profile) -> void:
	p.tutorial_done = true
	p.save()
