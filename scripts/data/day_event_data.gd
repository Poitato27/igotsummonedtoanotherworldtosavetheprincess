## A random day event (GDD §5, from run 3). Words come from writing/events.csv by `id`.
class_name DayEventData
extends Resource

enum Kind { TRAVELLING_MERCHANT, REFUGEES, TRAITOR, ENVOY, QUIET_WORD, OLD_FRIEND }

@export var id: StringName = &""
@export var kind: Kind = Kind.TRAVELLING_MERCHANT
## Gold for option A (0 = free).
@export var price: int = 0
## First day it can happen (days 2-4; An Old Friend from day 3).
@export var from_day: int = 2
## The partner's bond must be at least this (An Old Friend: heart 1 = 20).
@export var min_partner_bond: int = 0
@export var enabled: bool = true
