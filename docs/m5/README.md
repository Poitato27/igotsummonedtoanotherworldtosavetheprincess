# M5: Meta (unlocks, starting perks, difficulty, run-end)

GDD v1.7 §6. Built as small PRs.

## Part 1: the 10 unlockable units

- `ContentSet.unlock_units` holds the 10 units from the GDD unit table (2 free after run 1, 8 for Unlock
  Points). They are never in the shop until `NightOptions.unlocked_units` names them
  (`ContentSet.pool()`), so run 1 and every locked test stay the same.
- Units (`data/run1/units/`, names and ages from `writing/roster.csv`):

| Unit | Cost | Traits | Ability |
|---|---|---|---|
| Lirael Thornwood, Elven Ranger | 1 | Elven Archer | Shoots the target for 190 damage. |
| Sable Finch, Castle Spy | 1 | Royal Guard Rogue | Stabs the target for 170 damage and stuns it for 0.5 s. |
| Ithil Dawnreed, Elven Knife Dancer | 1 | Elven Rogue | Hits the target for 210 damage. |
| Thalia Mossvale, Elven Druid | 2 | Elven Cleric | Heals the most hurt ally and allies next to it for 180. |
| Vesna Kade, Smoke Runner | 2 | Flame Rogue | Hits the target for 170 damage and burns it for 45 a second for 3 s. |
| Sylvie Larkspur, Elven Spellsinger | 2 | Elven Mage | Hits the target and enemies next to it for 180 damage. |
| Kaelen Ashgrove, Elven Blademaster | 3 | Elven Rogue | Hits enemies next to him for 280 damage. |
| Odette Lark, Crossbow Captain | 3 | Royal Guard Archer | Shoots the farthest enemy in range for 320 damage and stuns it for 1 s. |
| Nyssa Silverbough, Moonbow | 4 | Elven Archer | Shoots the target and enemies within 2 hexes for 260 damage. |
| Vivienne Crane, Spymaster | 5 | Royal Guard Rogue | Stabs the target for 650 damage and stuns it for 1.5 s. |

- **Elven (2/4/6):** Elven units dodge plain attacks: 15% / 25% / 35% chance. Abilities and burns
  can't be dodged.
- **Rogue (2/4):** every Rogue jumps at fight start next to the enemy farthest back (lowest row, then
  lowest id), onto the free hex with the lowest index. With the trait on, their attacks crit for +50%:
  20% / 40% chance.
- Night Effects on dodge or crit (Fog, Holy Night, The King Rides Out) add or take away chance points
  (±15 points), only for units that have the chance. Max 80%.
- Dodge and crit rolls use the fight's own random stream, and only when a unit has a chance, so fights
  without Elven or Rogue units play exactly as before (the locked fight hash is unchanged).

Tests: `tests/unit/test_m5_units.gd`.

## Part 2: Unlock Points and the Unlocks page

- Data: `data/meta/meta_content.tres` (`MetaContent`: prices, point numbers, the free units) and one
  `UnlockData` per unlock in `data/meta/unlocks/`. Rules: `scripts/meta/meta_rules.gd` (pure, no Nodes).
- **Unlock Points** at run end = 1 per fight won + 3 per night survived + 5 per boss beaten + 15 for a
  win, times the difficulty bonus (+10% a level, Easy x0.75), rounded down. Floor 8 if you won 4+ fights
  or it is one of your first 3 runs. Starting a new run while one is saved counts that run as a loss
  with no floor. Once everything is bought, points go to Title points.
- **Run 1** gives Lirael (Elven Ranger) and Thalia (Elven Druid) for free; the run-end screen says so.
- **13 unlocks** for now: 8 units (15 / 25 / 40 points by tier), the 4 extra relics from M4 (25) and the
  Market (25). Starting perks join the list in part 3.
- `RunState.closed` = the unlock targets this run doesn't have (set by `RunFlow.new_run` from the profile,
  saved with the run). Closed units stay out of the shop, closed relics out of relic picks, a closed
  Market out of the day shop. Empty = everything open, which is what tests and bots use.
- **Market** (GDD §5): after Midnight the first reroll before each fight is free (`NightOptions.market_free_reroll`).
- **Unlocks page** on the start menu (`scenes/menus/unlocks_menu.gd`): A buys, ✓ marks what you have,
  the help line says how many points you still need.

Tests: `tests/unit/test_m5_meta.gd`.

## Part 3: starting perks

- Pick 1 on the start menu ("Starting perk" row, under Partner). Closed perks are greyed out; the help
  line shows the perk's text. Data: `data/meta/perks/*.tres` (`StartingPerkData`), listed in
  `MetaContent.starting_perks`. `RunFlow.new_run(..., perk)` only takes a perk that is open.
- Full Coffers (+15 gold) and Fortified (+10 max castle health) are free. Veteran (25), Tactician (15),
  Spymaster (15), Master Builder (25) and Collector (25) are unlocks. That makes the 18 unlocks,
  420 points in all.
- Tactician is hidden until Level Up is on (run 2, or Veteran start). Sworn Shield shows only for a partner
  at Heart 5 (100 bond and her Heart 3 challenge done; M6 adds the Heart 5 challenge).
- Where each one works: gold and castle health at `RunState.set_starting_perk`; Veteran in
  `RunState.start_level`; Tactician via `NightOptions.level_up_price`; Spymaster `DayState.scout_price`;
  Master Builder `DayState._building_price` (the run's first building level, rounded down, undo-safe);
  Collector in `RunState.offer_relics` (+1 choice; M4's Bounty pick doesn't use it); Sworn Shield via
  `NightOptions.partner_2star_night` (`NightState.partner_star`, also used for the enemy budget).
- The perk id for Spymaster is `spymaster_perk`, so it never clashes with the Spymaster unit.

Tests: `tests/unit/test_m5_starting_perks.gd`.

## Part 4: difficulty

- "Difficulty" row on the start menu: Normal, Easy, Level 1-5 (closed levels greyed out). Numbers in
  `MetaContent` (Difficulty group); rules in `MetaRules.set_difficulty` (castle health at run start) and
  `MetaRules.night_rules` (each night's options).
- Easy: castle health 60, Unlock Points x0.75, can't mix with levels, doesn't count as a best win.
- Level 1: enemy budget x1.1 (`NightOptions.difficulty_pm`). Level 2: castle health 35. Level 3: enemy
  health +10% (`FightSetup.enemy_health_pm`). Level 4: Night Effect nerfs -20% (`NightOptions.nerf_pm`).
  Level 5: no final boss retry (sets M4's `NightOptions.final_retry` to false). Each level keeps the
  rules below it. Unlock Points +10% a level.
- Opening levels: your first win opens Level 1; beating Level N with any partner opens N+1 (max 5).
- `Profile.best_difficulty` keeps the highest level beaten per partner; the Gallery shows "Best win".
- Fortified adds its +10 on top of the difficulty's castle health.

Tests: `tests/unit/test_m5_difficulty.gd`.

## Part 5: run-end screen and the Heart 3 backup

- 5 rows: result, Unlock Points (with what they buy next, and run 1's free units), gold in/out, the
  partner's next heart, top bond gains. Y (keyboard F) opens **More**: this run's difficulty and the best
  win with this partner, the starting perk, relics, the Heart 3 backup counter, and the full gold log
  (Gold in / Spent at night / Spent in the day, then one line per night and day, by source).
- **Heart 3 backup** (GDD §7): a romance option who reached 60 points in a run without her Heart 3
  challenge gets the backup (`Profile.heart3_armed`, set at run end). The next run with her as partner
  counts wins with her on the board; at 4 her Heart 3 opens ("she tells you anyway").
- Screens: `tools/dev/meta_screens.gd` (start menu, Unlocks page, run end, More) into `docs/m5/img/`.

Tests: `tests/unit/test_m5_run_end.gd`.

![Start menu](img/1_start_menu.png) ![Unlocks](img/2_unlocks_page.png)
![Run end](img/3_run_end.png) ![More](img/4_run_end_more.png)

## D44 difficulty check (B2 full runs, run 3, 600 runs each)

`tools/sim/run_parts.sh <name> 4 mode=full bot=B2 runs=600 [level=1-5 | easy=1] [unlocks=0]`, then
`python3 tools/sim/d44_report.py`. Data in `docs/m5/data/`. The level rows ran before "6 traits a night".

| Setup | Runs | Runs won | Fights won | Bosses beaten | Nights played |
|---|---|---|---|---|---|
| Normal, 18 starters only (`unlocks=0`) | 600 | 58.0% | 84.9% | 63.8% | 3.72 |
| Normal, all unlocks, 6 traits a night | 600 | 26.7% | 74.9% | 50.5% | 3.35 |
| Easy, all unlocks | 600 | 28.5% | 69.5% | 37.4% | 3.62 |
| Normal, all unlocks | 600 | 18.7% | 72.4% | 42.1% | 3.23 |
| Level 1 | 600 | 12.5% | 65.3% | 39.1% | 2.94 |
| Level 2 | 600 | 11.3% | 66.3% | 41.4% | 2.82 |
| Level 3 | 600 | 4.0% | 57.5% | 33.2% | 2.55 |
| Level 4 | 600 | 3.8% | 57.3% | 33.2% | 2.54 |
| Level 5 | 600 | 2.5% | 57.3% | 32.5% | 2.54 |

- Each level is harder than the one below (D44 shape holds). Level 3 (+10% enemy health) is the big step.
- **Found:** with all 10 unlock units open, B2 wins 19% of runs instead of 58%. Tonight still has 17
  units, so about 5 starters drop out each night and every trait gets thinner. Not the cause (tested,
  each ~same): Rogue jump off (19.3%), all 28 units every night (17.5%), Elven/Rogue values much higher
  (28% with 6 traits), 5 traits a night (27.3%).
- **Fix shipped:** "6 traits a night" (`EconomyConfig.tonight_traits`): once your units have more than 6
  traits, each night keeps 6 (partner's, her Heart 3 trait and the buffed trait first, the rest at
  random) and picks units with only those traits. 18.7% -> 26.7%. With only the 18 starters nothing
  changes (no extra random draw, locked hashes the same).
- **Still open (balance):** all-unlocks runs are about 30 points below the D8 target. Next step: a
  forced-unit sim (B2 forced to keep each unlock unit) to find which units pull runs down, then tune
  their numbers, or scale the enemy budget by how many units are unlocked.

### Each unlock unit open alone (B2, run 3, 600 runs each, 18 starters + that unit)

Base (18 starters only): **58.0%** runs won. Made with a local `open=<id>` sim switch (not on main yet,
it goes in after the M4 thread's next run_sim change); data `docs/m5/data/one_<id>.csv`.

| Unit open | Runs won | Fights won |
|---|---|---|
| Sable Finch (castle_spy, 1) | 57.5% | 84.7% |
| Ithil Dawnreed (elven_knife_dancer, 1) | 56.5% | 84.6% |
| Thalia Mossvale (elven_druid, 2) | 55.8% | 84.6% |
| Vivienne Crane (spymaster, 5) | 55.7% | 84.4% |
| Sylvie Larkspur (elven_spellsinger, 2) | 53.7% | 83.3% |
| Nyssa Silverbough (moonbow, 4) | 53.5% | 83.8% |
| Vesna Kade (smoke_runner, 2) | 53.2% | 83.5% |
| Lirael Thornwood (elven_ranger, 1) | 52.3% | 83.1% |
| Kaelen Ashgrove (elven_blademaster, 3) | 48.3% | 82.3% |
| Odette Lark (crossbow_captain, 3) | 46.7% | 82.1% |

- No single bad unit: every one costs 1-11 points, and they add up. A unit costs most where its cost
  tier is tight (the two 3-costs push 1 of the 4 starter 3-costs out of each night).
- So the drop comes from losing starters from tonight's list (the 18 starters work well together), more
  than from the new units being weak.
- **Proposal for the balance pass (M6/M7):** first try "tonight grows by 1 per 2 unlock units in a cost
  tier, copies per unit stay the same", then compare with a small enemy budget cut per unlock tier.
  Target: an all-unlocks profile within 10 points of a starters-only profile.
