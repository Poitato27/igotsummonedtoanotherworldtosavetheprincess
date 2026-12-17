## A Night Effect (GDD §4): "+1 [trait] tonight". No % buffs, no nerfs, never a ban.
## Rolled at random each dawn from day 2, only for a trait with 4+ units in your company, never twice a run.
class_name NightEffectData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var flavor: String = ""
## The trait that gets +1 trait count tonight (inside the buff limit).
@export var buff_trait: StringName = &""
## Card line, e.g. "+1 Knight tonight".
@export var buff_text: String = ""
