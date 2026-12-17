## What is turned on by run number (GDD §6 "Turn-ons by run"). One place for every turn-on.
class_name RunFeatures
extends Resource

## The first run number each system is on.
@export var level_up_from: int = 2
## Hire (2★) in the day shop.
@export var hire_from: int = 2
@export var speed_x2_default_from: int = 2
@export var events_from: int = 3
## Her ask (GDD §7) and partner +1 bond per win (not +2) from this run.
@export var asks_from: int = 3
## Lirael Thornwood and Thalia Mossvale join the company (GDD §6: run 2).
@export var recruits_from: int = 2
@export var bounty_from: int = 4
## Run 1 has no day 1: the run starts at night 1 prep.
@export var day_1_from: int = 2


## The run number the night code should see ("Veteran start" turns everything on).
func effective_run(run_number: int, veteran_start: bool) -> int:
	return maxi(run_number, bounty_from) if veteran_start else run_number


func has_day_1(run_number: int) -> bool:
	return run_number >= day_1_from


func has_events(run_number: int) -> bool:
	return run_number >= events_from

