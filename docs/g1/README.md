# G1: v1.9 core numbers

G1 from GDD §11: the fixed 20 units, the price pack, Hire 2★, War Chest, partner levers, the Night Effect
shape, one source for the numbers (CI check), and tuning steps 1-5 (§8c). Cloud only.

## What changed in the game

- **Same 20 units every run.** 18 starters + Lirael Thornwood and Thalia Mossvale (from run 2). The 8 other
  written units are off (`ContentSet.cut_units`, data kept). Tonight's units = your whole company minus your partner.
- **Night Effects** are all "+1 [trait] tonight". One only rolls for a trait with 4+ units in your company.
- **Day shop (§5):** Hire = a 1-2 cost unit at 2★ (◉3 × cost + 2, 1 a day, 3-cost with Hiring Sergeant).
  Level Up = ◉2 × level, 0/1/1/2 a prep by run. Hang Out (not partner) = +2 copies in the shop tonight.
  Heal ◉5 / ◉8. Scout and Market are off. Treasury ◉8 / ◉9, Barracks ◉18 / ◉28.
- **War Chest:** you carry at most ◉25 into a night (days 1-3); the rest stays home for the next day.
- **Castle Works** replace unit unlocks: Walls, Reserve, Tithe, Drill Yard (`data/meta/works/`).
  Unlock Points also buy relics 5-8 (15) and 4 perks (25). Floor 15 only on the first 3 runs.
- **Partner levers** on each unit: `partner_health_pm`, `partner_attack_pm`, `partner_2star_night`.
- **Clerics:** range 2, health ×0.9.
- **One source for numbers:** the GDD is in the repo at `docs/gdd/GDD.md`. `tests/unit/test_gdd_numbers.gd`
  fails CI when a marked GDD table or number and the data differ. Change both on purpose.
- **Nightly sim:** `.github/workflows/nightly-sim.yml` runs the D94 test (2,000 runs, run 3, Castle Works off,
  must land 45-55%).

## Tuning (GDD §8c steps 1-5)

All sims: B2 bot, Normal, smart day plan. "Run 3" = the 20 units, all run-3 features, Castle Works off.
"Full meta" = all Castle Works + Full Coffers + relics 5-8. Pilot sizes (400-1,000 runs) instead of 2,000;
ranges in brackets are 95%.

| Step | Knob | Before | After | Result |
|---|---|---|---|---|
| D9 fights 1-2 of night 1 (90%+) | night tune 1.00 → **0.50** on night 1 | 71.5% | **96.1%** | pass |
| D94 run wins, run 3 (45-55%) | night tune 1.12 / 1.10 / 1.00 → **1.20 / 1.18 / 1.08** | 54.2% (60.8% after the night-1 change) | **54.8%** (52-58) | pass |
| Close-fight band (25-40%) | measured after tick **500** (Final rush starts) | 65.6% at tick 400 | **35.0%** | pass |
| D9 bosses beaten (60-70%) | boss power 500 → **460** | 59.1% | **61.8%** | pass |
| Full meta (75-85%) | — | 83.6% | 81.0% | pass |

**Close-fight band:** the GDD said "after tick 400". Tick 400 is 20 s, but a normal fight is meant to last
20-25 s (§2), so most wins (median 21.6 s) counted as "close". The band now uses tick 500, the start of the
Final rush: 28% of wins go past it, 6% end with 2 or fewer units alive.

**Castle pressure (D106):** night base 1/2/4/5 and 1/3/4/5 were tried (400 runs each). Both doubled D37
(runs lost to one big hit: 5% → 17-21%, limit 10%) and the castle at day-4 dawn still stayed at 75-80%
(target 35-65%). B2 loses few fights (median 4 a run), so the median castle stays high whatever the night
base. Night base stays **1/2/3/4**. 45% of runs are hurt (under 75%) before day 4 (target 25%+). D106 is
re-run in G3 with castle states and Breach.

### Castle Works price-by-power (≥ 0.4 run points per 10 Unlock Points)

Each work at full rank vs none, 600 paired runs on run 3:

| Work | Price | Run points | Per 10 points | Change |
|---|---|---|---|---|
| Walls (2 ranks) | 120 | +7.3 | 0.61 | keep |
| Drill Yard (2 ranks) | 220 | +13.2 | 0.60 | keep |
| Tithe (2 ranks) | 110 | +4.0 | 0.36 | price 40 / 70 → **30 / 50** (0.50) |
| Reserve (+◉5) | 60 | −2.5 ± 3.8 | ~0 | price 60 → **20** |

Reserve gives about nothing to the bot at +◉5 or +◉10 (also tested): start gold is not what limits a run.
It stays as a cheap first buy. The tree is now 440 + 105 + 100 = **645 points**.

### Difficulty levels on full meta (D44: 8-12 points a level, Level 5 at 20-30%)

400 runs a level, full meta (run 5):

| Level | v1.9 rules | Win % | New rules | Win % |
|---|---|---|---|---|
| Normal | — | 80.2 | — | 80.2 |
| 1 | budget ×1.1 (×1.15 nights 2-3) | 69.8 | same | 69.8 |
| 2 | castle −5, Heal ◉7/◉10 | 66.8 | castle **−15** | 58.0 |
| 3 | Reroll ◉3 | 59.0 | same | 48.8 |
| 4 | budget ×1.2 | 36.5 | budget **×1.12** | 36.2 |
| 5 | no retry, enemy health +10% | 18.2 | enemy health **+5%** | 24.2 |

Steps are now 10 / 12 / 9 / 13 / 12 (Level 4's 13 is inside the noise of 400 runs). Malgrave's Level-4
double rule is not built yet (G3); recheck Level 4 then.

### Day prices (step 5)

D3 and D33 pass with the GDD price pack (see "Final check" below), so the prices stay. The full 24-cell
sweep (War Chest × Treasury × Barracks, 2,000 runs a cell) is for the big batch.

## Final check (the data in this PR)

| Check | Target | Run 3 (1,000) | Spend nothing (1,000) | Full meta (400) |
|---|---|---|---|---|
| Run wins (D94 / full meta) | 45-55% / 75-85% | **54.8%** (52-58) | 46.6% | **80.2%** (76-84) |
| Fights won (D9) | 75-85% | 83.7% | 84.3% | 90.4% |
| Fights 1-2 of night 1 (D9) | 90%+ | 96.1% | 99.5% | 100% |
| Bosses beaten (D9) | 60-70% | 61.8% | 62.1% | 70.0% |
| Lost fights a run, median (D8) | 3-7 | 4 | 4 | 2 |
| Close fights, nights 2-4 | 25-40% | 35.0% | 37.5% | 24.0% |
| Timeouts | under 5% | 1.8% | 1.9% | 0.9% |
| D37 (lost to one big hit) | ≤ 10% | 2.9% | 2.1% | 0% |
| Hurt before day 4 (D106) | 25%+ | 44.6% | 49.9% | 31.2% |
| Coffers at Start Night, median (D33) | ≤ ◉10 | 0 | 0 | 0 |
| Gold unspent when the last fight starts, median (D33) | ≤ ◉5 | 3 | 3 | 3 |

**D3:** smart day beats spend nothing by **+8.2** run points (target +4 to +10). Pass.

**D33 note:** gold at the very end of a run is ~◉27, but that is the pay for the last fight, the night and the
bench sale, which come after the last chance to spend. The GDD now measures the gold left unspent when the
last fight starts (median ◉3).

## Tools

- Full-run sims: `SIM_OUT=docs/g1/data tools/sim/run_parts.sh <name> 4 mode=full bot=B2 runs=1000 run_number=3 works=0`
  - `works=1` all Castle Works, `ranks=walls:2;drill_yard:1` some ranks, `start_perk=<id>`, `trait=<id>` (BT(x)),
    `level=<0-5>`, `plan=<0-7>` (nothing, heal, hire, treasury, barracks, buildings, smart, romance; default smart)
  - number overrides: `cfg.<field>=`, `day.<field>=`, `bld.<id>.<field>=`, `meta.<field>=`, `work.<id>.<field>=`
- Report: `python3 tools/sim/g1_report.py docs/g1/data/<name>.csv ...`; band check `tools/sim/band.py`.
- CSVs for every table above are in `docs/g1/data/`.
