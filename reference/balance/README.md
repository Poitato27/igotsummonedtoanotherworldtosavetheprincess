# Balanced unit numbers (kept from the old game)

These are the unit numbers from the old game on 18 Dec 2026 (GDD v1.9, tuned by the full-run sims:
Normal with no upgrades won about half the runs, with all upgrades about three in four). Use them as the
starting point for the new game's units; names, looks and story can change freely.

| File | What it is |
|---|---|
| [units_table.md](units_table.md) | Every unit in one table: cost, role, traits, health and attack at 1/2/3 stars, armor, attacks per second, range, mana, ability. |
| [units.csv](units.csv) | The same as a spreadsheet. |
| [traits_table.md](traits_table.md) | The 8 traits: how many units turn them on, and what they give. |
| [raw/](raw) | The exact old data files (Godot `.tres`) and the 3 scripts that turn them into fight stats, in case a number below needs checking. |

"Pool" in the table: **in the 20** = the 20 units every run used (18 from the start + 2 from run 2).
**cut (8)** = units cut on 17 Dec; numbers kept anyway.

## How a unit's stats are made

The table already does this math. All % values are "per mille" in the files (1000 = 100%), rounded down.

1. Start from the cost (1 to 5):

   | Cost | 1 | 2 | 3 | 4 | 5 |
   |---|---|---|---|---|---|
   | Health | 550 | 650 | 800 | 950 | 1100 |
   | Attack | 67 | 82 | 97 | 120 | 142 |
   | Armor | 25 | 30 | 35 | 40 | 45 |
   | Attacks per second | 0.65 | 0.70 | 0.75 | 0.80 | 0.85 |
   | Mana start / max | 0 / 60 | 0 / 70 | 20 / 80 | 30 / 100 | 40 / 120 |

2. Change by role:
   - Knight: health x1.25, attack x0.8, armor +20, range 1.
   - Archer and Mage: health x0.75, range 4.
   - Cleric: health x0.9, range 2.
   - Rogue: health x0.9, attack x1.15, range 1 (jumps to the back line).
   - Melee: no change, range 1.
3. Stars: health x1 / x1.8 / x3.24, attack and ability power x1 / x1.5 / x2.25.
4. Then traits, items and other bonuses (see `raw/scripts/combat_sim.gd`, `_make_unit`).

Mana: +10 per attack, +5 when hit (once per half second). Fight clock: 20 ticks per second, 35 s max
(45 s for bosses), extra damage from 25 s. Crits do x1.5. Dodge and crit chance cap at 80%.

Enemies, bosses and enemy types use the same cost tables; their raw files are in `raw/data/enemies/`.
Wave sizes, gold and shop numbers are in `raw/data/config/economy.tres` (with defaults in
`raw/scripts/economy_config.gd`).
