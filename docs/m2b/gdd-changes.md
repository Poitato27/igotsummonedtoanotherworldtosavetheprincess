# M2b: proposed GDD text

These are the changes M2b made while building the bots and the first big test runs. Each one comes
with text to paste into the GDD. All numbers come from the runs in [results.md](results.md).

## §3 Enemy strength (D9): new budget formula

The old formula made the first fight of each night the hardest one, and every fight after it far too
easy (B2 won 94% of runs and 97–100% of fights 2 to 6). Your army starts from zero each night, then grows
fast as you buy and combine. The enemy budget now grows just as fast.

> **Enemy budget** for night N, fight f: `Budget(N, f) = 8f − 4 + 6(N − 1)f`.
> That is `8f − 4` on night 1, `14f − 4` on night 2, `20f − 4` on night 3 and `26f − 4` on night 4.
> Big fights: the elite fight uses the same number (×1, the elite unit is the extra danger); the boss
> uses ×1.5 (bosses come in M4). A night tune of **100% / 112% / 110% / 100%** for nights 1 to 4 is applied to
> the table number before the partner, Bounty and difficulty. Max enemies = planned level + 2 (unchanged).
>
> | Night | Fight 1 | Fight 3 | Fight 5 | Big fight |
> |---|---|---|---|---|
> | 1 | 4 | 20 | 36 | 44 (elite) |
> | 2 | 10 | 38 | 66 | 94 → ×1.5 boss in M4 |
> | 3 | 16 | 56 | 96 | 136 (elite) |
> | 4 | 22 | 74 | 126 | 204 → ×1.5 boss in M4 |
>
> (Table numbers before the night tune and the partner add-on.)

D9 row "Sim" column, add: *(v1.8, M2b)* Passed with B2 (nights only, no days): fights won 82%, fights 1–2
of night 1 won 92%. Re-check in M3 (day gold) and M4 (bosses).

## §3 Castle (D8): passes with the new budget

> *(v1.8, M2b)* Sim with nights only: B2 wins 46% of runs and loses 4.6 fights per run (median 5);
> B0 wins 0.4%. Re-check when days (M3) and bosses (M4) are in.

## §4 Copies (D13): 1-costs get 11 copies

> Copies per unit by cost: **11 / 15 / 12 / 10 / 9** (was 10 / 15 / 12 / 10 / 9), refilled each night.

Why: with 10 copies the all-in reroll bot got a 3★ 1-cost in 41–50% of nights (the 95% range dipped
under 40% for three of the five partner costs). With 11 it is 52–55% for partners of cost 1, 3, 4 and 5,
and 64% (range up to 66%) with the 2-cost partner: her tier is short, so the short-tier rule moves
its odds to 1-costs. That one is inside the band but its range touches the top, so the rule to watch:

> If the 2-cost-partner D13 number goes over 65% in the M4 re-check (8 Night Effects), the short-tier
> rule changes first: a short tier's freed odds go only to the tiers above it (the GDD's own order:
> fix the odds rule before the copies).

A 3★ 3-cost at start level 7 stays far under 35% (7–17%), so 3-cost copies stay at 12. The bot spends
30+ gold to get its 3★ 1-cost in 84–90% of the nights it gets one (median 37 gold).

## §4 Shop odds (D10): define the test bot and the moment

> **D10 test bot ("focus bot"):** B2 that wants one unit: it buys every copy it sees, fills its board
> with other units but buys no extras, uses Level Up, and rerolls while it has 6+ gold.
> A chosen 3-cost (night 2: level 4, 30 gold) is 2★ by fight 5 in 60%+ of nights.
> A chosen 4-cost (night 3: level 5, 30 gold) is 2★ **before the big fight** in **55–80%** of nights
> (was 50–75%, with no moment given).

Why: the focus bot gets the 4-cost to 2★ before the big fight in about 78% of nights. We tried
4-cost copies 9 and 8 and lower 4-cost odds at levels 6–7: none moved it by more than 3 points,
because gold decides it, not the odds. A player who spends all their gold on one 4-cost on night 3
should usually get it to 2★ by the big fight; the focus bot is a best case, so normal play is lower.

## §8c Bots: how they are built (M2b)

> - **B0:** random legal moves (buy, sell, reroll, Level Up, place).
> - **B1:** buys the best units it can (cost, pairs, shared traits), swaps weak bench units for better
>   ones, rerolls only with 14+ gold, never uses Level Up. Knights and Royal Guard in front, other
>   melee in the middle, ranged at the back. Always places the partner.
> - **B2 (nights, M2b):** B1 + Level Up from fight 2 + up to 2 rerolls per prep when it has gold to
>   spare; at midnight it picks the trait with the most different units on its board and buys
>   toward it for the rest of the night. A new pick each night (the army resets). **BT(x):** B2 with
>   trait x from the first fight.
> - **Focus bot (D10)** and **all-in bot (D13)**: chase one unit (see D10, D13).
> - Bots play through the same actions as a player, so every bot night is a save that replays exactly.
> - **Run sim (M2b):** 4 nights in a row at start levels 3/4/5/5; castle health, gold (left over + night
>   pay) and used Night Effects / Midnight Bonuses carry over; a random romance option is the partner.
>   No day spending until M3.
> - **CI:** every push plays 200 bot runs (B0/B1/B2) and replays every 5th one from its saves.

## New: partner balance is far off (for the D23 check in M6)

With the new budget, B2 run wins by partner range from 29% (wildfire_scout) to 82% (Astrid,
winter_duchess). D23 wants all partners within 8 points. The answer, for M6's D23 sim:

> Partners use 3-cost stats **and a 3-cost ability**: each romance option gets a partner version of its
> ability, tuned so all partners are within 8 run points of each other in the forced 2,000-run sim.
> First candidate: Astrid's Frozen Road (300 damage + 1.5 s stun in a 2-hex area) drops to the 3-cost
> level (about 200 damage, 1 s stun, 1 hex).

M2b does not change partner numbers: partners and their perks are built in M6, and the D23 check runs
there on the full kits.
