# M2a: proposed GDD text

These are the changes M2a made while building. Each one comes with text to paste into the GDD.

## Roles: add Cleric

> **Cleric** (ranged healer): range 3 hexes, 85% of the health for its cost. Its abilities heal and shield
> allies, and Healing Power makes them stronger.

## Trait numbers (run 1)

> | Trait | Steps | What it does |
> |---|---|---|
> | Knight | 2 / 4 | Knights get +20 / +45 armor |
> | Archer | 2 / 4 | each attack gives Archers +5% / +10% attack speed (max 5 times) |
> | Mage | 2 / 4 | Mage abilities hit and heal 20% / 50% harder |
> | Cleric | 2 / 3 | all your units start with a 100 / 220 shield for 6 s; Clerics heal 20% / 40% more |
> | Royal Guard | 2 / 4 | Royal Guard get +15% / +30% health |
> | Order of the Flame | 3 / 5 | attacks burn for 20% / 40% of their attack each second, for 3 s |
> | Rogue, Elven | – | placeholder until their units get their kits |

## Base attack

> Base attack is 1.5× the old table: 67 / 82 / 97 / 120 / 142 for costs 1 to 5. (This was found in M1:
> with the old numbers too many fights ran out of time.)

## Wave budget tune

> The wave budget table stays the same. A per-night tune is applied before the partner, Bounty and
> difficulty: **60% / 85% / 150% / 150%** for nights 1 to 4. Order: table × night tune, then + partner,
> then × Bounty, then × difficulty. Check it again in M2b with the real bots.

## Elites before bosses

> Until bosses are in (M4), the big fight has 1 elite enemy (Siege Captain) instead of a boss.
> From night 2, the fight right after Midnight also has 1 elite.

## Midnight Bonus

> "Pick a free unit" is turned off until M4, because it needs the pick screen. Until then, the Midnight
> Bonus rolls from the other 9.
> A free unit that comes when the bench is full goes into a temporary 10th slot. When you press Ready,
> a warning shows once; if you press Ready again, that unit leaves for 0 gold.

## Shop

> Reroll also takes the lock off the shop.
> The copy that would finish a combine can always be bought, even when the bench is full.

## Start setups (test builds only)

> The 3 test setups give the total gold you start with: night 1 = level 3, 20 gold; night 2 = level 4,
> 30 gold; night 3 = level 5, 40 gold.

## D13 check

> Shop-only result (2000 nights each): a 1-cost 3★ on night 1 happens 58–67% of the time (band 40–65%).
> A 3-cost 3★ at level 7 happens 30–36% of the time (band ≤35%). Both are within 2 points of their band.
> No change yet; M2b checks them again with bots. If a fix is needed, change the odds rule first.

## Not built yet

> The side-step rule (a unit steps aside when its path is blocked) is not in M2a. Units still walk the
> shortest free path. Revisit in M3 if fights look stuck.
