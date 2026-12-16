# M2b: bots and the run sim

M2b adds test bots that play the game, a run sim that plays 4 nights in a row, replay tests, and the
first big test runs. The runs showed the enemies were far too weak, so M2b also sets new enemy numbers.

- Results with 95% ranges: **[results.md](results.md)** (made by `tools/sim/report.py`).
- Proposed GDD text: **[gdd-changes.md](gdd-changes.md)**.
- Raw rows: `data/*.csv` (final numbers), `data/before/` (the old numbers), `data/first_try/` (new enemy
  numbers, 10 one-cost copies), `data/sweep/` and `data/tries/` (the tries that led to the numbers).

## What is new

| Part | Where |
|---|---|
| Bots B0, B1, B2, BT(x), focus bot, all-in bot | `scripts/bots/bot.gd` |
| Run sim: a night, a full run, a "chase one unit" night | `scripts/bots/run_sim.gd` |
| Big test runs (CLI) | `tests/sim/run_sim.gd`, `tools/sim/run_parts.sh` |
| Report with 95% ranges | `tools/sim/report.py` |
| Replay fixtures (bot nights) + a folder for human playtest logs | `tests/replays/`, `tests/replays/human/` |
| Fixture maker (run it when game data changes) | `tools/sim/make_replays.gd` |
| Tests (10 new) | `tests/unit/test_bots.gd` |
| CI: 200 bot runs on every push, every 5th replayed | `.github/workflows/tests.yml` |

Bots play through the same actions a player uses (`NightState.buy`, `sell`, `move`, `reroll`, `level_up`,
`ready_up`), so every bot night is a real save: options + input log. That is what the replay tests and
the CI smoke sim check.

## Results in short

| Check | Band | Old numbers | New numbers |
|---|---|---|---|
| D8: B2 runs won | 40–60% | 94% | **46%** |
| D8: B0 runs won | under 10% | 14% | **0.4%** |
| D9: B2 fights won | 75–85% | 94% | **82%** |
| D9: night 1 fights 1–2 won | 90%+ | 88% | **92%** |
| D10: 3-cost 2★ by fight 5 (night 2) | 60%+ | – | **79%** |
| D10: 4-cost 2★ before the big fight (night 3) | 50–75% → 55–80% | – | **78%** |
| D13: 3★ 1-cost on night 1 (all-in bot), 5 partner costs | 40–65% | 41–50% (10 copies) | **52–64%** (11 copies) |
| D13: 3★ 3-cost at start level 7, 5 partner costs | 35% or less | – | **7–17%** |

Exact numbers and ranges are in [results.md](results.md).

## Changes to the game

- **Enemy budget:** `Budget(N, f) = 8f − 4 + 6(N − 1)f`, elite fight ×1, night tune 100/112/110/100%
  (was `6 + 4f + (N − 1)(f + 2)`, elite ×1.4, night tune 60/85/150/150%). The formula parts are in
  `EconomyConfig` (`budget_base`, `budget_per_fight`, `budget_night_per_fight`, `budget_night_add`).
- **1-cost copies 10 → 11.**
- **Tutorial:** the gentle first 3 fights now use 60% / 40% / 35% of the new budget, so they stay as easy
  as before.
- **Difficulty:** `NightOptions.difficulty_pm` (saved with the run, old saves load as 1000). The sim uses
  it; the Difficulty setting (D44) can use it later.
- **Saves:** the data check now includes the enemy budget and gold numbers, so a save from other numbers
  is refused instead of replaying wrong.

## Run the big tests yourself

```
tools/sim/run_parts.sh runs_B2 4 mode=runs bot=B2 runs=2000 seed=100000
tools/sim/run_parts.sh d10_3cost_night2 4 mode=d10 cost=3 night=2 level=4 gold=30 runs=2000 seed=400000
tools/sim/run_parts.sh d13_1cost_gate_warden 4 mode=d13 cost=1 night=1 level=3 gold=20 partner=gate_warden runs=2000 seed=500000
python3 tools/sim/report.py > docs/m2b/results.md
```

`run_parts.sh <name> <cores> ...` splits the runs over the cores. Try other numbers without changing
data with `cfg.<field>=<value>` (for example `cfg.copies_by_cost=11,15,12,10,9` or
`cfg.odds7=18,27,35,18,2`), or `difficulty=1300`. A full B2 run takes about 1 s on one core.

## Not in M2b (on purpose)

- No days: gold is not spent between nights yet (M3), so run results will move when buildings and
  Heal Castle come in. The tests re-run in M3 and M4.
- No bosses (M4): the big fights of nights 2 and 4 are elite fights for now.
- No human logs yet: drop playtest logs from `user://playtests/` into `tests/replays/human/` and the
  replay test plays them too.
- Partner balance (D23) is off (29–82% B2 run wins by partner); the fix is proposed for M6 in
  [gdd-changes.md](gdd-changes.md).
