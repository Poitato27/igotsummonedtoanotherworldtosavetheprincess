# Review round 2: what to fix, in order

The same seven reviewers as round 1 (new player, TFT veteran, UI and readability, art director, writing and
romance, code, game design) scored the game again on 19 Dec (main `b1caac6`), after the 149 round 1 fixes. They
used fresh tour shots of every screen at Steam Deck size and 1080p, the code and the GDD.

The average went from 4.7 to 6.1, and the lowest score from 2 to 4. No aspect is at 8 yet for any reviewer.
The weakest parts now are romance and story (5.4 average, lowest 4), meta between runs (5.9) and fight feel (6.1).
Scores: [R2-scores.md](R2-scores.md). Items: [fixlist.md](fixlist.md) under Round 2.

Of the round 1 items, 137 are now checked (a shot or the code shows them fixed) and 11 were not really fixed, so they
are open again. The reviewers wrote 110 new items, 45 of them "must". Many say the same thing from different sides,
so here they are grouped, most important first.

## A. Must fix: bugs, regressions and wrong text (cloud, small)

1. **The screen shows two gold numbers after a fight.** The round 1 fix that keeps the top bar on the fight you just
   played froze the top plate, but the gold coin by the shop moves on (5 vs 11, 3 vs 17). Hold both, or move both.
   Also check the +14 after a lost boss fight. (HUD-N6, HUD-T1, HUD-U1, HUD-C4, RULES-N13, R1-HUD-N9)
2. **The unit sheet runs under the Start fight seal.** The "If you buy her" trait rows and the Space chip cover each
   other, and at 1080 the sheet is cut off at the bottom. (PREP-N5, HUD-T3, PREP-U4, HUD-D7)
3. **One pad button, one job.** Y both locks and sells, RT is start fight, next tally tab and hold to skip, and
   letting go of a half-held Y flips the lock. (INPUT-U2, INPUT-U3, INPUT-C6, INPUT-T13, R1-INPUT-U7)
4. **Shop and sheet tell the truth.** The sheet keeps the old preview after a buy (PREP-T7), the "2/3" pill ignores
   2-stars (PREP-T2), "Hold S Sell" sits on the fifth card (HUD-T4, PREP-U10), and the bench-full hint only explains
   the mouse and lies over the units' feet (INPUT-T5, PREP-U9, HUD-N12).
5. **Save and rule bugs.** Continue replays the quit fight but never shows its result (SAVE-C1). A full bench at
   dawn silently sells a unit, maybe a 3-star (RULES-C3). Continue after tutorial fight 6 skips Isolde's Heart 1
   (TUT-C11). Giving up drops bond you are owed (SAVE-C13). Settings shows x1 at x0.5 (INPUT-C7).
6. **A heart that isn't written must not look ready.** The day screen glows and says "Heart 2 is ready", then Hang
   Out takes the gold and shows "This story isn't written yet". Until Heart 2 exists, hide it. (TALK-D2, TALK-C2)
7. **Words.** "Vex counts as 4 threat" (WORDS-W5), mana, taunts, Odds and "3 s" with no help (WORDS-N4, WORDS-W8),
   Holy night and Clear sky tips are half true (WORDS-W10), Hilde's and Tobin's ages fight their chats (RULES-W4),
   two favorite moments play the wrong lines (TALK-W2), "a normal night" and "night modifiers" (WORDS-W6, WORDS-W7),
   "lose +5 gold" (HUD-W9), two "first nights" (WORDS-W16), Skip tutorial never shows the arrival (TUT-N2).
8. **Text size and contrast, for real this time.** About 20 labels still skip the size table (castle panel at 15-16),
   INK3 is still used for words, and the day Tonight panel still has letter discs. (HUD-U5, HUD-U6, HUD-U8, HUD-D6,
   R1-HUD-U1, R1-HUD-U9, R1-HUD-U19)

## B. Must build or show

9. **Heart 2 for all 8 heroines**, plus the safe setups for Hearts 3 to 5. Only 8 of 40 scenes exist, and a heroine
   reaches Heart 2 in the first or second run. (TALK-W1, TALK-D1; a separate thread is writing these now)
10. **Sound.** There is none at all. The audio system, buses and placeholder sounds can be built in the cloud; music
    and voices need Jorn's PC. Fight barks come with it. (VOICE-D3, TALK-D4, VOICE-W13; a separate thread is on audio)
11. **The review shots must show the tutorial and the pad.** The tour turns the tutorial and tips off and plays with
    keys, so no one could check the tutorial run, the build tutorial, tips, a hard night, the boon pick, the Final
    stand, the Gallery or pad prompts by eye. Add a tutorial tour and a pad tour. (DOCS-N1, TUT-D11, CODE-U18, DOCS-C14)
12. **You can read a full board.** Your tall front row hides the enemy front row and the ghost wave. (FIGHT-N7,
    FIGHT-T6) Damage numbers still overlap and rise into the top bar. (FIGHT-T9, FIGHT-U12, FIGHT-A7, HUD-A6)

## C. Art (most needs Jorn's PC)

13. **Paint the 12 stand-ins.** Most cheap units share one red-haired face and robe, and since the bust fix their
    cards show the back of a head. Until batch 5 is painted, crop a front frame. (ART-N8, ART-T8, PREP-A8,
    R1-ART-A1, R1-ART-T18)
14. **No vector shapes on the painted day screen.** The wall box, the breach, the won-run banners and tonight's
    enemy banners are flat code shapes or hidden under a panel. (ART-A1 to A4, A5, A12)
15. **Bosses get their own bodies.** Vex is "she" but looks like her soldiers. (ART-N9, R1-ART-A2)
16. **Start a run and Hang Out sit on the grey clay yard.** (ART-A9, R1-ART-A6)

The nice items not listed above are in the fix list. They are small and can go in with the group they touch.
