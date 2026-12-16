# M2a: one full night with the shop

One full night of TFT: gold, a 5-card shop, reroll, lock, Level Up, combines (3 copies = 2★), traits,
the partner, Night Effects, the Midnight Bonus, enemy types, elites in the big fight, saves and Settings.
There are no days, bosses, bonds or meta yet; those come in later milestones.

Still placeholder art. The next milestone ("Playable build") adds the 3D board, the real UI and a tutorial.

| | |
|---|---|
| ![Start menu](img/01_start_menu.png) | ![Night card](img/02_night_card.png) |
| ![Prep with shop](img/03_prep_shop.png) | ![Fight](img/07_fight.png) |
| ![Midnight Bonus](img/08_midnight.png) | ![Settings](img/10_settings.png) |

## Run it

Open `project.godot` in **Godot 4.8** and press **F5**. The game starts in the start menu
(`scenes/menus/start_menu.tscn`).

**Start menu rows**

- **Continue**: only shown when there is a saved night.
- **Setup**: the night you start in. Each setup gives you that night's level and total gold:
  - Night 1, level 3, 20 gold, no Night Effect.
  - Night 2, level 4, 30 gold, Iron Rain.
  - Night 3, level 5, 40 gold, Holy Night.
- **Partner**: which romance option fights with you (♥ on the board).
- **Night Effect**: rolled, none, or pick one (a test option; in the real game it is always random).
- **Enemies**: rolled, or pick one of the 4 enemy types.
- **Start**, **Settings**, **Quit**.

## How to play

1. The **night card** shows the Night Effect, the enemy type and how many fights are coming. Press A.
2. **Prep:** buy units from the shop (bottom row), place them on your half of the board, then hold R2 to fight.
3. **3 copies** of a unit combine into a 2★ copy. **3 2★ copies** combine into a 3★ copy.
4. Win a fight: +5 gold, +2 for a win. Lose a fight: you lose castle health.
5. After the middle fight a **Midnight Bonus** card shows up (random, never picked).
6. The last fight is the **big fight**, with an elite enemy ("!"). The night ends after it, or when the castle falls.
7. At night end, the bench is sold and you get +5 gold for surviving the night.

| Button | Controller | Keyboard | Prep | Fight |
|---|---|---|---|---|
| Move cursor | D-pad / left stick | Arrows / WASD / mouse | move | – |
| Confirm | A | Space / Enter / left click | buy, pick up, place | – |
| Cancel | B | Backspace / right click | put back | – |
| Reroll | X | R | new shop, 2 gold | – |
| Lock / Sell | Y | F | tap: lock shop, hold: sell | – |
| Zone | L1 / R1 | Q / E | jump between board, bench, shop | – |
| Level Up | L2 | Z | +1 level, 6 gold | – |
| Ready | hold R2 | hold C | start the fight | tap: ×2 speed |
| Traits | View | V | traits panel | traits panel |
| Unit card | L3 | 1 | full unit card | full unit card |
| Shop chance | R3 | 2 | shop odds panel | – |
| Pause | Start | Esc | pause menu + Settings | pause |

**Auto-place** (on by default): a bought unit goes onto the board by role when there is room. Knights and
Royal Guard go to the front row, other melee to the second row, Archer, Mage and Cleric to the back row.

## Saves and playtest logs

- The night saves itself after prep starts, after Ready and after each fight result: `user://run_save.json`.
  The save is the starting options plus a log of every press, and loading plays the log again.
  If you quit during a fight, Continue puts you back at the start of that fight.
- When a night ends, a playtest log is written to `user://playtests/` with every action, the gold log
  and how long each prep took. Send these files with your notes.

On Windows, `user://` is `%APPDATA%\Godot\app_userdata\I Got Summoned to Another World to Save the Princess\`.

## Settings

Saved in `user://settings.cfg`: text size and UI scale (capped together at 175%), hold time 0.3 to 1.0 s
or press twice, auto-pause when the window loses focus, button hints, prep timer, fight speed,
auto result, auto-place, good-pick glow (a soft ★ on shop cards that finish a combine or fit your traits),
and volume sliders.

## Pass check (from the GDD)

- 2 of 3 testers want to play another night.
- Median prep time is 75 s or less for the first fight and 40 s or less after it.

The playtest logs measure the prep times.

## Change numbers and content

- `data/config/economy.tres`: gold, shop size, copies per cost, shop odds per level, Level Up price,
  partner, buff limit, wave budget tune per night.
- `data/run1/`: the 18 run-1 units, 8 traits, 8 Night Effects, 10 Midnight Bonuses.
  They are made by `godot --headless --path . -s tools/data/gen_run1.gd` from `writing/roster.csv`.
  Change the script, not the .tres files, or your change is lost the next time it runs.
- `data/enemies/`: enemy units and the 4 enemy types.

## Tests and numbers

```
GODOT=godot tests/run_tests.sh                                  # 144 tests
godot --headless --path . -s tests/sim/shop_math.gd -- trials=2000 out=docs/m2a
python3 tools/data/shop_sheet.py docs/m2a shop_math.xlsx        # spreadsheet with live formulas
```

- `shop_math_cost_table.csv`: median gold to get a 2★ and a 3★, by level and cost.
- `shop_math_d13.csv`: the GDD D13 check (chance of a 3★ from the shop alone).

**D13 result (2000 nights each):** a 1-cost 3★ on night 1 happens 57.6% to 66.6% of the time (band 40–65%).
A 3-cost 3★ at level 7 happens 29.5% to 35.8% of the time (band ≤35%). Both are within 2 points of the band.
M2b's run sim checks them again with real bots before any odds change.

## Choices made

- **Balance tune:** a simple greedy bot won only a third of the first two night-1 fights. Wave budgets are now
  scaled per night by `budget_pm_by_night` = 60% / 85% / 150% / 150%. The GDD table stays as it is.
  After the tune the bot wins about 88% / 91% / 94% of fights on the three setups.
- **Cleric** is a new role: range 3, 85% health.
- **Elites:** the big fight has an elite (Siege Captain) until bosses arrive in M4.
  From night 2 the fight after Midnight also has 1 elite.
- **Pick a free unit** (a Midnight Bonus) is off until M4, because it needs the pick screen.
- **Reroll** also takes the lock off the shop.
- The setups' gold is the total gold you start with, not extra gold.

Proposed GDD text for all of this: [gdd-changes.md](gdd-changes.md).

## Files

| Path | What |
|---|---|
| `scripts/night/night_state.gd` | the whole night as pure logic: every press is an action in a log |
| `scripts/night/prep_board.gd` | cursor and controls on top of NightState |
| `scripts/night/shop_odds.gd`, `tonights_units.gd`, `night_buffs.gd`, `night_options.gd` | shop odds, tonight's units, the buff limit, start options |
| `scripts/core/save_system.gd`, `settings.gd` | saves, playtest logs, Settings |
| `scenes/menus/` | start menu, Settings menu, the shared controller list |
| `scenes/night/night_screen.*` | the night screen (all modes) and `board_view.gd` (placeholder drawing) |
| `tools/data/gen_run1.gd`, `shop_sheet.py` | data maker and the shop spreadsheet |
