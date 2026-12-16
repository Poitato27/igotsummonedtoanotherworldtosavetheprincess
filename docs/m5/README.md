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
