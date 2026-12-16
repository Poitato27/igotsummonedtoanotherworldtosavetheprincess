# M4: the full run

M4 turns the 4 nights into a real run: bosses on nights 2 and 4, a retry for the last boss, Bounty from
run 4, 8 relics, and a test bot (B2) that plays whole runs with days, relics, perks and bosses.

- Proposed GDD text: **[gdd-changes.md](gdd-changes.md)**.
- Raw rows: `data/*.csv` (one row per run; columns at the top of each file).

## How to see it

Start a **New run** from the start menu (run 1 has bosses too).

- **Night 2, last fight:** Brannoc the Ram or Vex the Night Hunter. **Night 4, last fight:** Lord Malgrave.
  The stage text says "Boss: <name>!" and the boss model is 1.5× the size of other units.
- **Lose to Lord Malgrave with the castle still standing:** "The castle still stands", +10 gold, new shop,
  new prep, and a new version of the fight. Beating him wins the run.
- **Bounty (run 4 and later):** on the result banner after the fight before a big fight (nights 1–3),
  press **B / Backspace** to turn it on or off. Win: +8 gold and an extra relic pick (1 of 2).
  Lose: +3 castle damage.
- **Relics:** from run 2 the pick can show the 4 new ones (Old Comrades, War Drums, Hiring Sergeant,
  Fletchers' Guild). War Drums asks for a trait right after.

## What is new

| Part | Where |
|---|---|
| 3 bosses (data) | `data/enemies/boss_*.tres`, `ContentSet.boss_templates` |
| Boss strength, boss place on the board, Bounty budget | `scripts/night/wave_generator.gd` (`boss_placement`) |
| Boss nights, final boss retry, Bounty switch, relic effects at night | `scripts/night/night_state.gd` |
| 4 relics | `data/day/relics/`, `scripts/data/relic_data.gd`, `writing/relics.csv` |
| Relics, Bounty, bosses beaten in the run | `scripts/day/run_state.gd` |
| Result banner Bounty row, retry text, boss text | `scenes/night/night_screen.gd` |
| B2 full runs: 6 day plans, relic list, perk pick, Bounty modes | `scripts/bots/run_sim.gd` |
| Big full-run tests | `tests/sim/run_sim.gd -- mode=full ...` (see the top of the file) |
| Tests (12 new) | `tests/unit/test_m4.gd` |
| New numbers | `data/config/economy.tres` (boss_power_pm 500, bounty_budget_pm 1350), `data/day/buildings/treasury.tres`, `data/day/day_config.tres` |

Try other numbers without changing data:
`tools/sim/run_parts.sh <name> 4 mode=full bot=B2 runs=2000 run_number=3 [plan=0-5] [bounty=1|2] [cfg.<field>=] [day.<field>=] [bld.<id>.<field>=]`
(moves the CSV to `docs/m2b/data/`; the M4 ones were moved to `docs/m4/data/`).

## Results (B2, 95% ranges)

2,000 runs at run 3 (`m4_full_b2.csv`), 1,000 at run 4 with Bounty never / always / smart, same seeds.

| Check | Band | Result |
|---|---|---|
| D8: B2 runs won | 40–60% | **55.6%** (53.5–57.8) |
| D9: B2 fights won | 75–85% | **84.4%** (84.0–84.7) |
| D9: fights 1–2 of a night won | 90%+ | **91.1%** (90.7–91.6) |
| D9: bosses beaten | 60–70% | **62.0%** (60.5–63.6) |
| D37: lost runs lost on one fight that took 50%+ of the castle | 10% or less | **6.8%** (4.9–9.5) |
| D62: Bounty always on vs never (run 4) | −8 to 0 run points | **−1.1** (53.5% vs 54.6%) |
| D62: Bounty only at castle 25+ vs never | +1 to +6 | **+2.9** (57.5% vs 54.6%) |
| D62: relic gain with Bounty | positive | **+1.2 relics a run** (3.9 vs 2.7); gold at run end about the same |
| D3: best day plan vs the median plan | 5 points or less | **+8** (not met yet, see below) |

Runs with a final-boss retry win 70% of the time. Lost runs end on night 4 most (527 of 887), then
night 3 (191) and night 2 (169).

### Numbers set by these runs

- **Boss strength × 0.5** (`boss_power_pm 500`). At × 1.0 B2 beat only 17% of bosses and won 5% of runs.
  × 0.7 gave 42% bosses, × 0.5 gives 62%.
- **Bounty enemies × 1.35** (was × 1.25). At × 1.25 Bounty was free power: always-on +4.1 run points,
  smart +6.9. At × 1.5 always-on was −8.4. × 1.4 put smart use at −0.1. × 1.35 lands both checks.
- **Treasury +3 pay a level** (11 / 14, was 13 / 18) and **Hire = cost + 2** (was + 3). With the old numbers
  the Treasury plan won 69% and the Hire plan 35% (median 59%, best +10). Now the spread is 44–65%.

### Day plans (D3, D33): what is left

Day plan win rates at run 3: units (spend nothing in the day) 64.6%, Treasury 62.2%, Barracks 58.9%,
Heal 53.9%, Buildings 50.2%, Hire 44.2%. The best plan is +8 over the median (56.4%), so D3 and D33
("spend everything on units" vs "save for buildings" within 5 points) are not met yet.

What it means: in a 4-night run, gold kept for the night shop is still worth more than most day buys.
There is no interest at night, so this is not snowballing; the day buys simply pay back too slowly.
The plan for the balance pass (with M5's starting perks and difficulty levels in the sim):
first try Barracks 18 / 28 (was 24 / 36), then run the 6 plans again. These are gold numbers only;
no rule changes.

## Choices made

- **Boss strength from the budget share.** The boss gets 40% of the fight budget like the GDD says. A
  share bigger than one 5-cost turns into extra health, attack and ability power with a square root, so a
  boss grows with the night but doesn't explode on night 4.
- **Bounty sits on the result banner**, not on the prep screen: you decide when you see how the fight
  before went, and B is free on that banner.
- **Malgrave's Black Banner targets his own side** (lowest-health ally), so his shield and attack buff
  land on his units. An area ability that starts on himself would hit your units instead.
- **Old Comrades uses the trait you used most in the night's last fight**, from tonight's units: a 2-cost
  if there is one, else a 1-cost.
- **War Drums offers the traits of this run's units**, each with its main stat (Knight armor, Archer attack
  speed, Mage ability power, Cleric healing, Royal Guard health, and so on).
