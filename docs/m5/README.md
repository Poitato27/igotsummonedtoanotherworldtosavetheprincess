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
