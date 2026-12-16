# GDD text to update after M1

Proposed new text for each section. Every change comes from the M1 build or from Jorn's "plain TFT board" call.

## §4 Night: the autobattler

**Replace "The castle on the board" and "Moving and blocking" with:**

> **The board:** hex grid, 7 wide × 4 deep on each side. Your units start on your half; the enemy wave
> starts on the other half. No castle parts on the board. The last team standing wins.
>
> **Moving and blocking:** every unit blocks its hex (1 per hex). A unit that is not in range of its target
> moves one hex along a BFS path over free hexes to the closest free hex next to the target.
> Fixed neighbor order everywhere: E, NE, NW, W, SW, SE. If no path exists, it goes for the nearest foe
> it can reach (fewest steps; ties: lowest id); otherwise it waits. Two units that want the same hex on the
> same tick: the lower id moves. Move speed: 1 hex per 10 ticks (Raiders: 7).

**Replace "Who enemies attack" with:**

> **Who attacks whom:** every unit attacks the nearest foe (ties: lowest id). Taunt overrides this.
> Ambushers: at the start of the fight, in id order, each jumps next to your lowest-id ranged unit
> (range 3+) that still has a free hex next to it; in a fight they hit ranged units in range first.

**Enemy types table:**

| Enemy type | Style | Rule |
|---|---|---|
| Raiders | Fast flankers | Move 1 hex per 7 ticks, 90% health |
| Engineers | Armored siege crews | +15 armor |
| Ambushers | Back-line jumpers | Jump onto your ranged units at fight start |
| Shieldwall | Tough front line | +10 armor |

**Traits table, Royal Guard row:** "Royal Guard: +15% / +30% health, and 15% / 30% less damage while next
to another Royal Guard. Main stat: Health."

**Base 1★ stats, Attack column:** 67 / 82 / 97 / 120 / 142 (was 45 / 55 / 65 / 80 / 95).

## §3 Run structure

**Losing a fight:** `Damage = N + threat of enemies still alive`, minimum 1. Big fight: `2N + threat`.
(Drop "+2 if the gate fell".)

**Enemy strength:** budget order is "table number (with elite/boss ×) → + partner → × Bounty and difficulty".
(Drop "+ `2 + N` per tower".)

## §8a How a fight works

- Ids at fight start: your units by hex index, then enemies by hex index.
- End of fight, checked at the end of each tick: all enemies dead → **win** (even if your side died in the same tick);
  none of your units left → **loss**; tick 700 (boss 900) → **loss**.

## §12 Decisions log

- New row: *(M1)* Plain TFT board, no castle parts in fights (Jorn, 16 Dec). Test: fight report, timeouts under 5%.
- D4, D4a–D4e, D47 (gate and tower checks) and D60 (gate pathing): retired.
- D14 note: base attack ×1.5 after the M1 fight report (median 28 s → 22 s, timeouts 19–23% → 3.5%).
