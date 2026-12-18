## Every gold, health and shop number of a run in one place (GDD sections 4, 5 and 6). Change numbers in
## data/config/economy.tres, not in code. Building buy numbers live on the buys (data/buildings/*.tres) and
## night modifier numbers on the modifiers (data/run/modifiers/*.tres).
## Percentages are per mille (1000 = 100%) unless the name says pct.
class_name EconomyConfig
extends Resource

const PATH := "res://data/config/economy.tres"

@export_group("Run")
@export var start_gold: int = 10
@export var castle_health: int = 60
## Units that can fight on your board on nights 1..10. Night 0 has first_night_team.
@export var team_size: Array[int] = [3, 4, 5, 5, 6, 6, 7, 7, 8, 8]
@export var first_night_team: int = 3
## Price to reach Keep tier 2, 3, 4.
@export var keep_prices: Array[int] = [15, 25, 40]
## Castle income at dawn: income_base + the night number.
@export var income_base: int = 3

@export_group("Fights")
@export var gold_per_fight: int = 5
@export var gold_win: int = 1
@export var gold_elite_win: int = 3
@export var gold_boss_win: int = 8
## Gold when the Final stand starts.
@export var gold_final_stand: int = 10
@export var reroll_price: int = 2

@export_group("Shop")
## Copies of each unit in the shared pool, by cost 1..5.
@export var pool_copies: Array[int] = [11, 15, 12, 10, 9]
## Shop odds in % by Keep tier (rows) and cost (columns).
@export var shop_odds: Array[Array] = [
	[70, 30, 0, 0, 0],
	[45, 35, 20, 0, 0],
	[30, 33, 25, 12, 0],
	[20, 27, 28, 18, 7],
]

@export_group("Castle buys")
## Interest: +1 gold for every interest_step gold you have, up to interest_max.
@export var interest_step: int = 10
@export var interest_max: int = 3
## Repair: repair_price, then repair_step more for each one after it.
@export var repair_price: int = 6
@export var repair_step: int = 2
@export var repair_health: int = 5
## Max castle health for each Walls level.
@export var walls_health: int = 5
## Power buys: from the surcharge_from-th one in a day, surcharge_step more for each.
@export var surcharge_from: int = 3
@export var surcharge_step: int = 5
@export var loan_gold: int = 15
@export var loan_back: int = 20
@export var savings_gold: int = 2
## Train recruit: train_cost_x x the unit's cost, plus the buy's own price.
@export var train_cost_x: int = 4
## Open the gate: shop odds moved, by cost 1..5 (the 1-costs give up what the 4- and 5-costs get).
@export var open_gate_odds: Array[int] = [-6, 0, 0, 4, 2]
## Barracks: gold instead of a unit (full bench, or level 1 from barracks_gold_night on).
@export var barracks_gold: int = 2
@export var barracks_gold_night: int = 5
## Great Hall level 3: Dinner gives every heroine you own this much bond.
@export var dinner_bond: int = 4
## Kitchens level 3: a Feast also heals the castle this much.
@export var feast_heal: int = 2
## Training Field level 3: Drill also gives every unit this much mana at the start of each fight.
@export var drill_mana: int = 20

@export_group("Difficulty")
## Story: enemies have less health, castle has more.
@export var story_enemy_health_pm: int = -200
@export var story_castle_bonus: int = 20
## Levels 1 and 4: enemies have more health. Level 3: rerolls cost more. Level 5: castle health lower.
@export var level_enemy_health_pm: int = 50
@export var level_reroll_price: int = 3
@export var level5_castle_loss: int = 10

@export_group("Renown")
@export var renown_per_night: int = 8
@export var renown_per_win: int = 1
@export var renown_run_win: int = 30
## +pct Renown for each difficulty level.
@export var renown_level_pct: int = 15

static var _main: EconomyConfig


## The config the game uses (data/config/economy.tres).
static func main() -> EconomyConfig:
	if _main == null:
		_main = load(PATH) as EconomyConfig
		if _main == null:
			_main = EconomyConfig.new()
	return _main


## Words in buy texts that come from these numbers: "{loan_gold}" -> "15".
func text_tokens() -> Dictionary:
	return {
		"{loan_gold}": str(loan_gold), "{loan_back}": str(loan_back), "{savings_gold}": str(savings_gold),
		"{interest_step}": str(interest_step), "{interest_max}": str(interest_max),
		"{repair_health}": str(repair_health), "{train_cost_x}": str(train_cost_x),
		"{dinner_bond}": str(dinner_bond), "{feast_heal}": str(feast_heal), "{drill_mana}": str(drill_mana),
		"{surcharge_step}": str(surcharge_step),
	}
