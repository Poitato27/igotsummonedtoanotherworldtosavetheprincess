## A Night Effect (GDD §4): one buff and one nerf for tonight. Rolled at random each dawn from night 2.
## Buff: +1 trait count, or +15% of the trait's main stat. Nerf: -15% of another trait's main stat
## (nerfs are off on runs 1-2).
class_name NightEffectData
extends Resource

enum BuffKind { TRAIT_COUNT, MAIN_STAT }

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var flavor: String = ""
@export var buff_trait: StringName = &""
@export var buff_kind: BuffKind = BuffKind.MAIN_STAT
## MAIN_STAT: per mille of the trait's main stat (150 = +15%). TRAIT_COUNT: +this many.
@export var buff_value: int = 150
@export var nerf_trait: StringName = &""
## Per mille, negative (-150 = -15%).
@export var nerf_value: int = -150
## Card lines ("Rogue +15% crit chance"). Data check: the card shows max 3 facts.
@export var buff_text: String = ""
@export var nerf_text: String = ""
