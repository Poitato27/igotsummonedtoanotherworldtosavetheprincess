# M6: proposed GDD text

## §7 Partner perks: the 10 perks (hearts 2 and 4)

> | Romance option | Heart 2 perk | Heart 4 perk |
> |---|---|---|
> | Isolde (Knight-Commander) | **Front Oath**: in the front row, +25% health | **Last Stand**: once a fight, under 30% health, 40% less damage for 3 s |
> | Maren (Court Mage) | **Midnight Oil**: starts every fight with +30 mana | **Study Group**: while she is on the board, your other Mages get +15% ability power |
> | Greta (Mercenary Captain) | **Paid in Full**: +1 gold for every fight won with her on the board | **Crew Rates**: while she is on the board, your other Archers get +15% attack speed |
> | Elodie (Royal Physician) | **Bedside Manner**: in the back row, +25% healing | **Doctor's Orders**: while she is on the board, your Knights get +15% health |
> | Sera (Flame Spellblade) | **Show-Off**: in the front row, +20% attack | **Hates to Lose**: once a fight, under 40% health, 30% less damage for 4 s |
>
> - Every % bonus from a perk counts toward the +30% limit on one stat (§4 one stacking rule).
> - "Paid in Full" gold shows in the gold log as "partner perk".

## §7 Heart 5: add

> - The 3 counters (night 4 boss beaten with her on the board; boss wins with her on the board; runs with
>   her as partner that reach night 4) count only once she has **Heart 3 done and 80+ points** (Heart 4).
>   A won final-boss retry counts as a night 4 boss win.
> - The run-end "More" page shows her Heart 5 progress: "beat the night 4 boss with her on the board, or
>   1/3 boss wins with her, or 0/2 runs to night 4 as partner".
> - Until one path is done, her bar stops at Heart 4 (100/100 shows ♥4).

## §7 Bond rewards: add

> - **Outfits:** a normal unit's Step 2 opens a second outfit. Pick it in the Gallery on her page ("Outfit ·
>   First outfit / Step 2 outfit"). It shows on the board and in chats. The art file is
>   `art/units3d/<id>/<id>_outfit2.glb`; until it exists the stand-in model shows the unit in other colors.
> - Romance options #1–#5 don't get outfits from hearts; their rewards are scenes and perks.
> - **Gallery unit page:** "About <name>" (name, title, age, classes, pitch line and short bio from
>   writing/roster.csv), then the chats, the outfit row and, for #6–#8, "Hearts · Story coming soon".

## §7 Lord Malgrave's lines: add

> - Before every boss fight his boss line shows on the prep panel (and plays when voiced).
> - When a romance option's Heart 3 opens, he taunts the castle about her before the **next** boss fight of that
>   run (night 2 or 4), one taunt per boss fight, oldest first. No taunt on a final-boss retry.

## §8 / §10 Content pack and Adult content

> - The pack is `adult_pack.pck` next to the game's .exe, with `res://adult_pack/manifest.json` and its scene
>   texts in `res://adult_pack/scenes.csv` (key, scene). The base game holds no explicit text: the
>   `scene_adult` column in writing/chats.csv holds only `[ADULT SCENE: …]` placeholders (a test checks it).
> - The Settings row "Adult content" shows only when the pack is installed. Values: "Off" (default) and
>   "On: I am 18 or older". Picking On is the one-time 18+ confirm. A saved "on" without that confirm loads as off.

## §12 Decisions: add the M6 results

> - D43 and D23: see docs/m6/README.md.
