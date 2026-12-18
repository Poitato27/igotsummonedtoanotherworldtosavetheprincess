## Every fight number in one place (GDD section 5). Change numbers in data/config/fight.tres, not in code.
## Percentages are per mille (1000 = 100%). Times are in ticks (20 per second).
class_name FightConfig
extends Resource

@export_group("Clock")
@export var ticks_per_second: int = 20
## 35 s, and 45 s with a boss.
@export var max_ticks: int = 700
@export var max_ticks_boss: int = 900
## Final rush: from 25 s every hit deals +50%.
@export var overtime_tick: int = 500
@export var overtime_damage_pm: int = 1500
## One attack is ready when progress reaches this (attack speed x1000 is added each tick).
@export var attack_progress_full: int = 20000

@export_group("Base 1-star stats by cost 1..5")
@export var base_health: PackedInt32Array = PackedInt32Array([550, 650, 800, 950, 1100])
@export var base_attack: PackedInt32Array = PackedInt32Array([67, 82, 97, 120, 142])
## Attacks per second x1000.
@export var base_attack_speed: PackedInt32Array = PackedInt32Array([650, 700, 750, 800, 850])
@export var base_armor: PackedInt32Array = PackedInt32Array([25, 30, 35, 40, 45])
@export var base_mana_start: PackedInt32Array = PackedInt32Array([0, 0, 20, 30, 40])
@export var base_mana_max: PackedInt32Array = PackedInt32Array([60, 70, 80, 100, 120])

@export_group("Roles")
@export var knight_health_pm: int = 1250
@export var knight_attack_pm: int = 800
@export var knight_armor_flat: int = 20
@export var ranged_health_pm: int = 750
@export var ranged_range: int = 4
@export var cleric_health_pm: int = 900
@export var cleric_range: int = 2
@export var rogue_health_pm: int = 900
@export var rogue_attack_pm: int = 1150
@export var melee_range: int = 1
## Ticks per hex step (10 ticks = 2 hexes a second).
@export var move_ticks: int = 10

@export_group("Stars 1/2/3")
@export var star_health_pm: PackedInt32Array = PackedInt32Array([1000, 1800, 3240])
@export var star_attack_pm: PackedInt32Array = PackedInt32Array([1000, 1500, 2250])
@export var star_ability_pm: PackedInt32Array = PackedInt32Array([1000, 1500, 2250])

@export_group("Mana")
@export var mana_per_attack: int = 10
@export var mana_when_hit: int = 5
@export var mana_when_hit_cooldown_ticks: int = 10

@export_group("Chances")
@export var crit_damage_pm: int = 1500
@export var max_chance_pm: int = 800
