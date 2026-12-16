# M1: fight prototype

The first playable piece: one night of TFT-style fights. You place units on your half of a hex board,
the enemy wave stands on the other half, and the last team standing wins. A lost fight costs castle health.
No gold, shop odds, days or bonds yet. Those come in M2a and later.

![Prep](img/prep.png)
![Fight](img/fight.png)

## Run it

**Just play (Windows):** download `SummonedToSaveThePrincess_windows.zip` from the **Latest build** release
on GitHub (Releases page), unzip it and run `SummonedToSaveThePrincess.exe`. Windows may say the app is
unsigned: click "More info", then "Run anyway". A new build is made at most once a day (04:00 UTC, only when
main changed), or by hand: Actions → windows-build → Run workflow.

**From the editor:**

1. Open the repo folder in **Godot 4.8** (Project Manager → Import → `project.godot`).
2. Press **F5**. (Since M2a the game opens in the start menu; the M1 prototype scene was replaced by the night screen.)

You don't need to wire anything up in the editor. The GUT plugin is already turned on (bottom panel → GUT).

## How to play

1. **Recruit** (bottom row) gives you a free copy of any of the 6 units. It goes to the bench.
2. Pick a unit up from the bench. The cursor jumps onto the board, so you can place it right away.
   That's 2 presses. Your unit limit is your level (3 on fight 1, +1 every 2 fights).
3. The faded red units on the top half are the next wave. The panel shows "Lose = −X castle health".
4. **Hold R2 (C)** to start the fight. **R2 (C)** in the fight toggles ×2 speed.
5. Your board stays between fights. The night is over after the last fight, or when the castle falls.

| Button | Controller | Keyboard / mouse | Prep | Fight |
|---|---|---|---|---|
| Move cursor | D-pad / left stick | Arrows / WASD / mouse hover | move (the board, bench and recruit row are one space) | – |
| A | A | Space / Enter / left click | recruit, pick up, place | – |
| B | B | Backspace / right click | put back | – |
| Hold Y | Y | F | sell (M1: the unit just leaves) | – |
| L1 / R1 | LB / RB | Q / E | jump between zones | – |
| Hold R2 | RT | C | Ready | tap: ×2 speed |
| View | View | V | traits panel | traits panel |
| L3 | L3 | 1 | full unit card | full unit card |
| Start | Menu | Esc | pause menu | pause |

X (reroll), L2 (Level Up) and R3 (shop chance) are already in the button map, but they only show a
"comes in M2a" note for now. All inputs are named `InputMap` actions (see `scripts/core/input_actions.gd`).

**Pause menu:** pick the enemy type (Shieldwall, Raiders, Engineers, Ambushers) and the night (1–4),
then restart with the same seed or a new one.

## Change numbers and content

Everything is data. Open the files in the editor's Inspector:

- `data/config/economy.tres`: stats by cost, roles, stars, mana, fight clock, castle health, waves.
- `data/units/*.tres`: the 6 units (cost, role, traits, ability made from the 12 shared effects).
- `data/traits/*.tres`: Knight, Archer, Royal Guard.
- `data/enemies/*.tres`: the shared enemy set and the 4 enemy types.
- `data/m1_content.tres`: the list the prototype loads.

## Tests and sims

```
GODOT=/path/to/godot tests/run_tests.sh                                        # 70 GUT tests, prints TESTS_RUN
godot --headless --path . --script res://tests/sim/speed_gate.gd               # M1 sim speed gate
godot --headless --path . --script res://tests/sim/fight_report.gd -- fights=500   # fight length, timeouts, wins
```

CI (`.github/workflows/tests.yml`) runs the tests and the speed gate on Linux and Windows.
The locked fight hash test checks that a fight plays out the same way on both.

## M1 "done when" status

| Check | Result |
|---|---|
| Sim speed gate: 10 fights/s per core, full grid ≤ 12 h on 8 cores | **Pass.** 46 fights/s on one cloud core (debug build). The full grid needs about 4.8 h on 8 cores. |
| Is a fight fun to watch and set up? | **Needs a playtest by Jorn** (controller, Steam Deck size 1280×800). |

## Code map

| Path | What |
|---|---|
| `scripts/core/` | `Pcg32` (our own RNG), `DetHash`, `RngStreams` (one seed formula), `Int64`, `FixedMath`, `Hex` (board grid), `InputActions` |
| `scripts/data/` | Resource classes: `UnitData`, `TraitData`, `AbilityData`, `EffectData`, `EnemyTypeData`, `EconomyConfig`, `ContentSet` |
| `scripts/combat/` | `CombatSim` (headless, deterministic), `CombatUnit`, `FightSetup`, `FightResult`, `HexPathing` (BFS) |
| `scripts/night/` | `WaveGenerator`, `CastleState`, `NightRunner`, `PrepBoard` (prep logic, no Nodes), `SimBoards` |
| `scenes/night/` | `fight_prototype.tscn` and its scripts: `BoardView` (placeholder drawing), `PauseMenu` |
| `tests/` | GUT tests (`unit/`), sims (`sim/`), `run_tests.sh` |

## Choices made in M1

Each choice follows a best practice. The proposed GDD text is in [gdd-changes.md](gdd-changes.md).

1. **Plain TFT board (Jorn).** There's no gate or towers on the board. Two teams fight, and the last team
   standing wins. A loss costs `N + threat of enemies still alive` castle health (`2N + ...` for big fights).
   Without towers, the enemy budget has no tower add-on.
2. **Units block hexes, and moving is a BFS over free hexes** with the fixed neighbor order (E, NE, NW, W, SW, SE).
   If a unit can't reach its target, it goes for the nearest foe it can reach. The old pathing flag is gone,
   because it was only there for Raiders walking to the gate.
3. **Royal Guard** was "bonus next to the gate". It's now +15% / +30% health, and 15% / 30% less damage next to
   another Royal Guard. That keeps it a placement trait.
4. **Enemy types:** Raiders are fast (7 ticks per hex), Engineers are armored (+15), Shieldwall is tough (+10 armor),
   and Ambushers jump onto your lowest-id ranged unit at the start of the fight.
5. **Move speed:** 10 ticks per hex (2 hexes per second), close to TFT.
6. **Attack is 1.5× the GDD table.** At the old numbers, 19–23% of fights ran out of time and the median fight
   was 28 s. The sanity bands are timeouts under 5% and a median of 15–30 s. At 1.5× it's 3.5% and 21.7 s.
   Stars, roles and "2★ cost N ≈ 1★ cost N+2" don't change.
7. **Godot 4.8** (the latest stable), GL Compatibility renderer (light, 2D, Steam Deck friendly), GUT 9.7.1.
8. **M1 scope:** a free recruit row stands in for the shop, the level follows the planned level, and big fights
   (elite and boss) wait for M4, so M1 plays the night's normal fights.
