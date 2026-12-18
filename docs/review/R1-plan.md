# Review round 1: what to fix, in order

Seven reviewers (new player, TFT veteran, UI and readability, art director, writing and romance, code, game design)
went over the whole game on 18 Dec (main `2211390`), using fresh shots of every screen from title to run end at
Steam Deck size and 1080p, the code and the GDD. They wrote 165 items, 72 of them "must". Many say the same thing
from different sides, so here they are grouped into 18 fixes, most important first. The ids point into
[fixlist.md](fixlist.md).

## A. Must fix: bugs and wrong text (cloud, small, do first)

1. **Pad X sells your unit when you meant to reroll.** X is both Reroll and Sell. Sell goes to a hold on its own
   button. (T3, U7)
2. **The top bar moves on before you close the result.** After the night 5 boss loss it already says "Night 6,
   normal night". Keep it on the fight you just played. (T1, U6, N8, D23)
3. **Your Order of the Flame units stand on red rings, like enemies.** Your units get one team colour, red is only
   for enemies. (T2, A3)
4. **Malgrave's guards fight but are never drawn.** The last fight of the run has damage from nowhere. (C1)
5. **Save and rule bugs:** New run overwrites a saved run with no warning or Renown (C3). "Reach night 4" can never
   open castle level 2 (C4, D3). The shop pool loses 5 cards every night (C2). A Battle plan unit stays on the
   board a night too long (C5). Focus is lost after pause on Hang Out and run end (C6, C7).
6. **Texts that are wrong:** Upgrade Keep says "one more unit on the board" (D10, W3). The pause note says runs
   are lost on quit (C8, W10). Two "first nights" (W4). Role words reuse trait names (W5). "Hang Out" spelled four
   ways (W7). Great Hall promises Hang Out with any unit (W6). The advisor tip changes after each buy (W9, C21).
7. **Layout breaks:** the traits scroll cuts off the 6th trait and never shows a 7th (T6, U2). The "Your team"
   ribbon covers the hint, and the empty right side is wasted (T7, U3, N7). Damage numbers pile on each other
   and on the bars (U4, A7, T16).
8. **Text too small and faint on the Deck.** Most text is 10 to 13 px there, grey on parchment is about 3:1.
   One size table, nothing under 16 px on the Deck. (U1, U9)

## B. Must build: what the game is missing

9. **Tutorial run and tips** (GDD section 7). Nothing teaches bench, star-ups, traits, reroll or lock, and
   `tutorial_done` is never read. A new player quits on the first prep screen. (N1, N2, D1, N3, N4, N10)
10. **Show the stakes and teach while playing:** "If you lose: up to N castle" in prep (D8, N5, T12), hard nights
    marked on the run map (D5), pad button prompts and a real lock icon instead of "L" (U8, N9, T15), every panel
    reachable on a pad (U10).
11. **Star-ups and selling you can feel:** "2/3" on shop cards, a glow when buying will combine, a pop when it
    does (T4, N4, A17). While dragging, the shop row turns into "Sell for N gold" (T8).
12. **Bosses and the Final stand land:** a boss card with name and rule, a boss on the field (not 8 raiders),
    a boss bar, Malgrave lines, a visible Final stand. (D6, D7, A2, W19, W20)
13. **Romance and story pay off:** every heart scene is still "[being written]" (W1, D2, C9). Put in the three
    approved stories as Heart 1 for Isolde, Greta and Maren. Add a short arrival scene before night 0 (summoned,
    Greywall, Malgrave, "no princess" joke) so the title means something (W2). Each heroine her own run end line
    (W8).
14. **Settings saved, and the ones the GDD lists** (text size, colour-blind rings, reduced motion, auto-continue
    results, adult toggle). Fight speed resets every launch now. (D9, C14, U21)
15. **Faster play:** Skip a fight from run 2, x4 speed, results that go on by themselves as the GDD says. A run is
    53 fights. (T9, D12, T22)
16. **Every Renown buy does something:** about 670 Renown of castle levels buy nothing ("Nothing new yet").
    Hide them or give them a real effect, and the GDD gets a line for each level. (D4, C18, D25)

## C. Must paint: art (PC jobs, one at a time)

17. **Kill the stand-ins:** 12 of 20 units are recoloured Maren or Isolde (five same red-haired women on the
    wall), every enemy is one raider, the animals are flat shapes, shop cards are letters, 6 of 8 heroines have no
    portrait plate. Paint them with the 3D-guided method, busts on shop cards. (A1, A2, A4, A5, T5, U5, N6)
18. **One look and fight juice:** the anime plate, gouache units, oil backdrop and clay yard clash. Pick gouache,
    bring plates to it (A6). Real hits, deaths, painted arrows and spells instead of glow dots and rings (A8, A9).
    The Victory box covers the board, against the "board clear of UI" rule (A10, U22).

## Big ideas the crew liked (not must, for Jorn to steer)

- **Gear from elite fights** (pick 1 of 3, put it on a unit), plus small boon picks after nights 2 and 7, so each
  run gets a direction early. Today a night is only buy, sell, move. (T20, T21)
- **Scout the whole night:** all 5 waves are known in a PvE game, so let pips and the empty right side show them.
  (T19, T7)
- **The advisor matters:** she brings her heroine night into the run, and stands full figure on the wall. (D18)
- **Building level 3 is a new way to play, not +2%.** (D19)
- **A run chronicle** on the run end screen ("how the run went"), and a Gallery for seen hearts. (D21, D22)
- **Dawn view shows damage:** cracks, smoke, a breach when the castle is low. (D14)

## What the crew said the game does best

- The **why line** after each fight ("The Order of the Flame trait needed 1 more unit.") plus the **ghost enemies**
  in prep: you see the exact wave and get one plain lesson. TFT never tells you why you lost. (4 of 7 reviewers)
- The **advisor tips**: every number in them is true, and each heroine sounds like herself.
- Your army **stands on the castle wall** above the field. No other autobattler does that.
- The **fight sim is fully deterministic**: same seed, same fight, after any load.
