# M3 part 1: the day and the full run

A run is now 4 nights with a day before each night (GDD §3, §5). You buy castle buildings and units in the
day, and the run carries your gold, castle health, buildings and bond from night to night.

![Day shop, Castle tab](img/06_castle_tab.png)

## How to play it

Start menu → pick your **Partner** → **New run**. On your first run there is no day 1: night 1 starts at once.
After each night: "Run saved. Good place to stop." → **Next Day** (A) or **Quit to Menu** (B).
**Continue the run** on the start menu brings you back to the day shop or the next prep.
**Veteran start** turns on everything that normally opens on runs 2–4 (Level Up, events, Night Effect nerfs).

A day goes: **Dawn** (your partner's dawn line, Chapel healing, last night's damage) → an **event** (from run 3)
→ the **day shop** → hold R2 for **Start Night** ("Carry 32g → tonight +13 pay").

| Day shop | Controller | Keyboard | Mouse |
|---|---|---|---|
| Pick a row | D-pad | Arrows | hover |
| Castle tab / Units tab | L1 / R1 | Q / E | click the tab |
| Buy the row (Units tab: Hire) | A | Space | click the row or Hire |
| Hang Out | Y | F | Hang Out button |
| Undo the last buy on the row | B | Backspace | right click or Undo |
| Units: Tonight / All filter | X | R | click the filter |
| Start Night | hold R2 | hold C | Start Night button |

![Units tab](img/07_units_tab.png)

## What is in

| GDD | Built |
|---|---|
| §3 run | 4 nights, castle health / gold / buildings / used Night Effects and Midnight Bonuses carry over. Night pay +8 at the start of every night (Treasury 13 / 18). Run end screen (nights survived, gold in/out, partner bond, top bond gains). |
| §5 day | Dawn, the dawn card pinned on the right, the 6 events, the day shop in 2 tabs with daily limits and undo, Start Night. |
| §5 buildings | Treasury, Barracks, Chapel (Market is in the data, hidden until unlocks in M5). The 3D castle shows each level; plots you don't own yet are wooden frames. |
| §5 buys | Hire (cost + 3, 2nd +2, max 2, cost 1–3), Heal Castle (6 then 9, +6), Scout (4, every wave tonight), Hang Out (3 then 5, +6 bond; partner = Rested, +20 mana every fight). |
| §6 turn-ons | `RunFeatures` (data/day/run_features.tres): day 1 from run 2, Level Up from run 2, events and nerfs from run 3, Bounty from run 4. |
| §7 bond | Bond points on the profile (user://profile.json), +1 per win for each unit on the board at fight start (partner +2), Hang Out +6, partner events +5, max 40 a run, bars of 20 / 100, "Full for this run", "Bar full". |
| §3 gold log | Every day buy is its own gold-log line; the run log always adds up (tested). |

Numbers are data: `data/day/day_config.tres` (prices, limits, bond), `data/day/buildings/*.tres`,
`data/day/events/*.tres`. Event words come from `writing/events.csv`, the dawn line from
`writing/voiced_lines.csv` (a copy of `tools/voice/lines.csv`, because `tools/` is not in the game; a test fails
if the two differ).

## Choices made (open questions answered)

- **Event once a run.** The GDD doesn't say if an event can repeat. Each event happens at most once a run.
- **A Quiet Word rewards:** reply A gives +2 gold after fight 1, reply B gives 1 free reroll tonight (as in
  `writing/events.csv`).
- **Traitor in the Walls costs 6** (GDD). `writing/events.csv` said 9; fixed. Event prices on the card now
  always come from the data.
- **Hang Out with a unit not in tonight's list** swaps out the last unit of the same cost that no buy needs, so
  the list keeps 5/4/4/3/2 by cost. (On run 1 every unit is already in the list, so it gives bond only.)
- **Refugees** put their unit on the bench like a Hire, but don't count toward the 2 Hires.
- **Travelling Merchant** is not offered when tonight's start level is already 7.
- **Undo prices:** the nth buy of a kind always pays the nth price, so undoing the 1st drops the 2nd to the
  1st price, as the GDD says.
- **Bond from wins** is added when the night ends (the night replays from its log, so this can't double).

## Still to build in M3

Next PRs on this branch line: step and heart chats at dawn + a Gallery stub; the 4 simplest relics and the
night-end relic pick; the partner perk pick; "+1" bond marks on the fight result and the bond bar in the
night's side panel; the fixed run-1 night-1 seed and night-1 tips inside the run; the string table and
banned-word lint; full button remapping and gameplay settings; B2 day plans (after the M2b bots land). The
Knight-Commander art test is on Jorn's PC pipeline.

## Tests and pictures

```
GODOT=godot tests/run_tests.sh       # tests/unit/test_day.gd: 23 day and run tests
xvfb-run -a -s "-screen 0 1280x800x24" godot --path . --rendering-driver opengl3 --resolution 1280x800 -s tools/dev/day_screens.gd -- out=docs/m3/img
```

| | |
|---|---|
| ![](img/02_night_end_run_saved.png) | ![](img/03_dawn.png) |
| ![](img/04_event.png) | ![](img/08_scout.png) |
| ![](img/10_night_2_prep.png) | ![](img/11_run_end.png) |
