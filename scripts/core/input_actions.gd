## The one button map (GDD §4). Every input is a named InputMap action (set in project.godot).
## Controller first; keyboard and mouse do the same things.
##
## | Action        | Controller        | Keyboard            | Prep                          | Fight            |
## |---------------|-------------------|---------------------|-------------------------------|------------------|
## | cursor_*      | D-pad             | Arrows / WASD       | move cursor                   | -                |
## | stick_*       | Left stick        | -                   | move cursor (snaps to 6 dirs) | -                |
## | confirm       | A                 | Space / Enter       | buy / pick up / place         | -                |
## | cancel        | B                 | Backspace           | cancel / put back             | -                |
## | reroll        | X                 | R                   | reroll (M2a)                  | -                |
## | lock_sell     | Y                 | F                   | tap: lock shop (M2a), hold 0.5 s: sell | -       |
## | zone_prev     | L1                | Q                   | zone back                     | -                |
## | zone_next     | R1                | E                   | zone forward                  | -                |
## | level_up      | L2                | Z                   | Level Up (M2a)                | -                |
## | ready_speed   | R2                | C                   | hold 0.5 s: Ready             | tap: x2 speed    |
## | view_info     | View / Back       | V                   | traits panel                  | traits panel     |
## | pause         | Start / Menu      | Escape              | pause menu                    | pause            |
## | unit_card     | L3                | 1                   | full unit card                | full unit card   |
## | shop_chance   | R3                | 2                   | Shop chance panel (M2a)       | -                |
## | scroll_up/down| Right stick       | Page Up / Page Down | scroll side panel             | -                |
## Mouse: hover moves the cursor, left click = confirm, right click = cancel.
class_name InputActions
extends RefCounted

const CURSOR_LEFT: StringName = &"cursor_left"
const CURSOR_RIGHT: StringName = &"cursor_right"
const CURSOR_UP: StringName = &"cursor_up"
const CURSOR_DOWN: StringName = &"cursor_down"
const STICK_LEFT: StringName = &"stick_left"
const STICK_RIGHT: StringName = &"stick_right"
const STICK_UP: StringName = &"stick_up"
const STICK_DOWN: StringName = &"stick_down"
const CONFIRM: StringName = &"confirm"
const CANCEL: StringName = &"cancel"
const REROLL: StringName = &"reroll"
const LOCK_SELL: StringName = &"lock_sell"
const ZONE_PREV: StringName = &"zone_prev"
const ZONE_NEXT: StringName = &"zone_next"
const LEVEL_UP: StringName = &"level_up"
const READY_SPEED: StringName = &"ready_speed"
const VIEW_INFO: StringName = &"view_info"
const PAUSE: StringName = &"pause"
const UNIT_CARD: StringName = &"unit_card"
const SHOP_CHANCE: StringName = &"shop_chance"
const SCROLL_UP: StringName = &"scroll_up"
const SCROLL_DOWN: StringName = &"scroll_down"

const ALL: Array[StringName] = [
	CURSOR_LEFT, CURSOR_RIGHT, CURSOR_UP, CURSOR_DOWN,
	STICK_LEFT, STICK_RIGHT, STICK_UP, STICK_DOWN,
	CONFIRM, CANCEL, REROLL, LOCK_SELL, ZONE_PREV, ZONE_NEXT, LEVEL_UP, READY_SPEED,
	VIEW_INFO, PAUSE, UNIT_CARD, SHOP_CHANCE, SCROLL_UP, SCROLL_DOWN,
]

## Seconds a hold needs (sell, Ready). Settings can change this from 0.3 to 1.0 s (M2a).
const HOLD_SECONDS: float = 0.5
