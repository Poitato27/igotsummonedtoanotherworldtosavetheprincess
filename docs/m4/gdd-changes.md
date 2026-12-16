# M4: proposed GDD text

## §3 Bosses: add under "3 bosses"

> - **Boss strength.** The boss takes 40% of the fight's enemy budget (as the GDD says). It is one 5-cost,
>   1-star enemy with extra health, attack and ability power: `bonus = sqrt(share ÷ 5) × 0.5`, never below
>   +0%. Example: a share of 20 gives +0% … a share of 80 gives +100%. (Full strength, × 1.0, made bosses
>   win 83% of the time; × 0.5 puts B2 at 62% boss wins, inside the 60–70% band.)
> - **Boss skills:**
>   - **Brannoc the Ram** (front line): *Ram Charge*, hits every unit next to him for 260 and stuns them for 1.5 s.
>   - **Vex the Night Hunter** (back line, aims at the farthest unit): *Officer Hunt*, one shot for 420 that
>     stuns for 1 s.
>   - **Lord Malgrave** (front line): *Black Banner*, his side near him gets a 300 shield (4 s) and +25%
>     attack (5 s).
> - Night 2 picks Brannoc or Vex at random (wave stream, fight 0). Night 4 is always Lord Malgrave.
>   The tutorial level has no boss; every real run (run 1 too) has bosses on nights 2 and 4.
> - Boss models stand 1.5× the size of other units until the real boss models come in.

## §3 Final boss retry: add

> - A retry remakes the whole boss fight (new wave seed and new combat seed, retry index +1), opens a new
>   shop, and goes back to prep. The result banner says "The castle still stands. +10 gold. Fight
>   Lord Malgrave again after a new prep." A save made during a retry replays it exactly.
> - **Beat the night 4 boss = run won.** Living through night 4 without beating Malgrave can't happen
>   (the castle falls first or you retry).

## §3 Bounty: change "enemy budget × 1.25" to **× 1.35** (D62 sim: × 1.25 made Bounty free power), and add

> - The Bounty row sits on the **result banner before the big fight** (the banner that shows after fight
>   f−1), button **B / Backspace**: "Bounty: off. Enemies +35%. Win: +8 gold and an extra relic.
>   Lose: +3 castle damage." It can be turned off again until
>   you press Ready. It can't be turned on in a retry.
> - With Bounty on, the prep text says "Bounty is on: +35% enemies, win +8 gold and an extra relic."
> - The extra relic pick: after the normal relic pick, pick 1 of 2 (the 2 are drawn from the relics you don't
>   have, with a second relic stream draw).

## §4 Relics: the 4 relics added in M4

> | Relic | What it does |
> |---|---|
> | **Old Comrades** | Each night from night 2 starts with a free 1★ 2-cost unit (1-cost if none) of the trait you used most in last night's final fight, from tonight's units. |
> | **War Drums** | Pick a trait right away (from the traits of this run's units). It gets +15% of its main stat for the rest of the run (Knight armor, Archer attack speed, Mage ability power, Cleric healing, Royal Guard health, and so on). |
> | **Hiring Sergeant** | A Hire gives 2 copies of the unit instead of 1. |
> | **Fletchers' Guild** | Archers cost 1 gold less in the shop (never less than 1 gold). |
>
> - Run 1 offers only the first 4 relics. From run 2 all 8 can be offered (the M5 unlock list may close the
>   4 new ones until bought).
> - Two relics change what you buy (Hiring Sergeant, Fletchers' Guild), as §4 asks.

## §5 Day shop: change two numbers (D3 sim)

> - **Treasury:** level 1 = night pay 8 → **11**, level 2 = **14** (was 13 / 18). Prices stay 10 / 14.
> - **Hire** = unit cost **+ 2** (was + 3); the 2nd Hire in a day still costs 2 more.
>
> Why: with the old numbers B2 won 69% of runs with the "Treasury" plan and 35% with the "Hire" plan
> (median plan 59%). D3 wants the best plan at most 5 points above the median.

## §12 Decisions: add the M4 results

> - D9: B2 fights 84%, fights 1–2 91%, bosses 62% (boss power × 0.5). D8: B2 runs 56%.
> - D37: 6.8% of lost runs were lost on one fight that took 50%+ of the castle.
> - D62: Bounty × 1.35: always on −1 run point, only at castle 25+ +3, +1.2 relics a run.
> - D3 / D33: best day plan +8 over the median after the Treasury / Hire change; Barracks price is next.
