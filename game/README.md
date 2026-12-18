# The game (Godot 4.8)

The Godot project lives in this folder, so the art and pipeline folders around it are never imported.
The design is [`docs/GDD.md`](../docs/GDD.md); the build order is its section 14.

| Folder | What's in it |
|---|---|
| `src/core/` | Hex grid, whole-number math, our own random numbers (PCG32) and hash. |
| `src/data/` | The resource types: units, traits, abilities, enemy types, fight numbers. |
| `src/combat/` | The fight sim. Headless, whole numbers only, same seed = same fight. |
| `src/run/` | A run: `RunState` (gold, castle, Keep, board and bench, day buys), the shop pool, `RunBot`. |
| `src/castle/` | The castle: `BuildingData` / `BuyData`, `Castle` (building and castle levels bought with Renown), `CastleBuys` (every building's day buys: waits, Camp orders, run-buy prices, the power-buy surcharge, and what they do to fights and shops), and the castle grounds screen (`scenes/castle.tscn`). |
| `src/night/` | A night: `NightState` (prep, shop, fights, gold, why line), `WaveBuilder`, night modifiers. |
| `src/hangout/` | Bond and hearts (`Bond`), the Hang Out screen (`Hangout.open(id)`, `scenes/hangout.tscn`), the evening player and short evenings. |
| `src/meta/` | What lasts between runs: `Profile` (`user://profile.json`) and `RunSave` (the run in progress, `user://run.json`, saved after every action). |
| `data/` | The content as `.tres` files: 20 units, 7 traits, `config/fight.tres`, and `content.tres` (the list of everything), `enemies/` (enemy bodies, types, bosses, and night 0's wild animals: Wolf, Boar, Bear) and `run/run_content.tres` (enemies and the 8 night modifiers), `boons/` (`BoonData`, listed in `boons.tres`), `buildings/` (the 12 buildings and their buys). |
| `tests/` | GUT tests. `tests/golden/old_sim_fights.json` holds 100 fights from the old game's sim. |

## Run the tests

```bash
GODOT=/path/to/godot game/tests/run_tests.sh
```

The script fails if fewer tests ran than `tests/EXPECTED_TESTS` says. Raise that number when you add tests.

## The two fight checks

- **Old sim fights:** the new sim must play the 100 stored fights exactly like the old balanced sim did
  (same winner, length, damage and event hash). They were made on branch `archive/main-2026-12-18`.
- **Locked fight hash:** one fixed fight in `tests/unit/test_determinism.gd`. CI runs it on Linux and
  Windows. If a fight rule changes on purpose, update the number and say why in the PR.
