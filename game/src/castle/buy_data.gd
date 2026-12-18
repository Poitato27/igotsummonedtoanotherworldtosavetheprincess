## One thing you can buy inside a building in the day (GDD section 6, "What you can buy in each building").
## The rules live in CastleBuys; this holds the numbers and the words.
class_name BuyData
extends Resource

## &"night": lasts tonight. &"run": the rest of the run. &"now": a one-off buy (no icon) that happens
## right away: Hire, Train recruit, Repair, Dinner.
@export var id: StringName = &""
@export var display_name: String = ""
## What it does, in one plain line. "{v}" is replaced by `shown` for the building's level, "{price}" by
## the first price, and EconomyConfig words like "{loan_gold}" by their numbers.
@export var effect_text: String = ""
## The line at building level 1, 2, 3 when a level changes what it does ("" or missing: effect_text).
@export var effect_texts: PackedStringArray = PackedStringArray()
@export var kind: StringName = &"night"
## Price of the 1st, 2nd, 3rd ... buy in a run. Past the end: the last price + `price_step` for each one more.
@export var prices: PackedInt32Array = PackedInt32Array([0])
@export var price_step: int = 0
## Most buys in a run (0 = no limit). `max_by_level`: the building's level is the limit (the Bank's Savings).
@export var max_buys: int = 0
@export var max_by_level: bool = false
## Night buys: nights to wait after you use it (1 = skip the next night).
@export var wait: int = 0
## The wait at building level 1, 2, 3 when it changes by level (empty: `wait` at every level).
@export var waits: PackedInt32Array = PackedInt32Array()
## Feast, Drill and Shield wall: one Camp order a night, then wait 1 night before any of them.
@export var camp: bool = false
## Power buys cost more when you buy a lot in one day (3rd +5, 4th +10, 5th +15).
@export var power: bool = true
## Run buys you can buy once a night (Hire, Train recruit).
@export var once_a_night: bool = false
## Building level you need for this buy.
@export var level_needed: int = 1
## What you pick when you buy it: &"" (nothing), &"hire", &"unit_1star", &"trait", &"heroine".
@export var pick: StringName = &""
## Not on the last night (the Bank's Loan).
@export var not_last_night: bool = false
## Effect number at building level 1, 2, 3 (per mille for % buys, flat for armor).
@export var values: PackedInt32Array = PackedInt32Array()
## The same numbers as shown to the player, for "{v}".
@export var shown: PackedInt32Array = PackedInt32Array()


func value_at(level: int) -> int:
	if values.is_empty():
		return 0
	return values[clampi(level, 1, values.size()) - 1]


func text_at(level: int) -> String:
	var t: String = effect_text
	if level >= 1 and level <= effect_texts.size() and effect_texts[level - 1] != "":
		t = effect_texts[level - 1]
	if not shown.is_empty():
		t = t.replace("{v}", str(shown[clampi(level, 1, shown.size()) - 1]))
	if not prices.is_empty():
		t = t.replace("{price}", str(prices[0]))
	if t.contains("{"):
		var tokens: Dictionary = EconomyConfig.main().text_tokens()
		for k: String in tokens:
			t = t.replace(k, tokens[k])
	return t


func wait_at(level: int) -> int:
	if waits.is_empty():
		return wait
	return waits[clampi(level, 1, waits.size()) - 1]


## Price of the next buy when you already bought it `bought` times this run.
func price_after(bought: int) -> int:
	if prices.is_empty():
		return 0
	if bought < prices.size():
		return prices[bought]
	return prices[prices.size() - 1] + price_step * (bought - prices.size() + 1)
