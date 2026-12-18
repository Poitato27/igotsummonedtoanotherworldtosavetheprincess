# GDD audit: every feature in the design doc against the game

Checked: `main` at 0503396 (18 Dec 2026), `docs/GDD.md` v2.2 as it is on main. All paths are under `game/`
unless they start with `docs/` or `tools/`. Review ids (R1-...) come from `docs/review/fixlist.md`.
"Step N" is the build order step in GDD section 14 that builds it.

## 1. Count

**172 features: 102 done, 33 partial, 20 missing, 17 content.**

(Section 15 and 16 items are not counted. They are in the "Later" list at the end.)

---

## 2. Missing and partial, most important first

| # | GDD section | Feature | Status | What's there now (file:line) | What's missing |
|---|---|---|---|---|---|
| 1 | §7, step 6 | Tutorial run: 6 fights, one night, Isolde free, one lesson per fight, shop 1-2 cost, Isolde's Heart 1 at the end. The tutorial run has no advisor pick. | MISSING | `Profile.tutorial_done` is saved (src/meta/profile.gd:25, 107, 124) but nothing reads it. "New run" goes to night 0 (src/ui/game_flow.gd:40-46). | The whole tutorial run. GDD step 7 says no build goes to Jorn without it. R1-TUT-D1, R1-TUT-N1. |
| 2 | §7, §6, §4 | Build tutorial: build Barracks, Bank and Training Field for free, +40 Renown once. Castle level 1 "needs build tutorial". New player sees a bare keep. | MISSING | The three buildings are `free = true` and on from the start (data/buildings/barracks.tres, bank.tres, training_field.tres; src/castle/castle.gd:44-46; src/run/run_state.gd:90). | The build tutorial, the 40 Renown, and the empty castle at the start. R1-TUT-D1, R1-META-N20. |
| 3 | §7 | Tips: one at a time on the real screen, the thing is lit and the rest dims, one sentence; first-time tip for each buy; every tip goes to a Tips page. | MISSING | Nothing (no tip layer, no Tips page; grep finds none). | The tip layer, the tip texts and the Tips page. R1-TUT-N2, R1-DAY-N11, R1-MENU-D22. |
| 4 | §4, §5 | "If you lose: up to N" is always shown in prep. | PARTIAL | `NightState.at_stake()` (src/night/night_state.gd:246). Shown only in the empty unit sheet (src/ui/unit_sheet.gd:107), so it goes away when you point at a unit. The top plate shows only gold (scenes/night.gd:214). | Always on screen in prep. R1-PREP-D8, R1-HUD-N5, R1-HUD-T12. |
| 5 | §5 | Bosses: full title in a boss intro, boss stands out, Malgrave says a line before each boss fight. | MISSING | Boss rules work in the fight (src/combat/combat_sim.gd:320-392). No intro card, no boss bar, no line. Bosses use the raider stand-in art (src/board/unit_art.gd:12). | Boss card (name, rule, answer), boss bar, Malgrave line (text now). R1-FIGHT-D6, R1-FIGHT-N16, R1-TALK-W20. |
| 6 | §5 | Final stand: you see it, get +10 gold and a new prep, run end says so. | PARTIAL | Rule works (src/night/night_state.gd:355-361, 367-368). scenes/night.gd never reads `final_stand`; the result says "Defeat" / "Next fight". | A "Final stand" result, banner and run end line. R1-FIGHT-D7, R1-FIGHT-W19. |
| 7 | §2 rule 4, §4, §6 | Run map shows every night's kind from the start (calm, normal, hard, boss) and what the Watchtower scouted. | PARTIAL | Shields mark only boss nights (scenes/day.gd:177-184). Scouted nights are a text list in the Tonight panel (scenes/day.gd:235-250). | Hard nights on the map, and scouting on the map. R1-DAY-D5. |
| 8 | §13, §11 | Balance tests (16 tests) and three bots (simple, good, greedy) playing thousands of runs. | MISSING | One simple bot (src/run/run_bot.gd:1-3). Its test runs 200 runs and checks nothing (tests/unit/test_run.gd:382-394: `assert_gt(wins + 1, 0)`). | Good bot, greedy bot, and every test in the §13 table with its pass band. Step 3 and 4 "done when" depend on them. |
| 9 | §11, §5 | CI check: fails if a number in the marked GDD tables differs from the data. Budget table "checked by CI". | MISSING | Tests check code against numbers typed into the test (tests/unit/test_run.gd:215-219, test_data.gd:68). Nothing reads docs/GDD.md. | A check that reads the GDD tables and compares them with the data. |
| 10 | §5, §10 | Fight result shows 2 s (win) / 3.5 s (loss), then moves on; "wait for a press" is a setting. | MISSING | The result box always waits for a press (scenes/night.gd:373-453). | Auto-continue and the setting. R1-FIGHT-T22, R1-FIGHT-D12. |
| 11 | §5, §10 | From run 2 you can skip a fight to its result (hold R2). | MISSING | `BoardView.skip_fight()` exists (src/board/board_view.gd:610) but nothing calls it. | Skip button / hold R2, gated on run 2. R1-FIGHT-D12, R1-FIGHT-T9. |
| 12 | §10, step 10 | Settings: text size, text time, fight speed default, hold times, color-blind rings, reduced motion, music / voice / sound volume, fullscreen and resolution, adult toggle. Saved. | PARTIAL | 3 rows: fight speed, window/fullscreen, one sound volume (src/ui/settings_panel.gd:26-32). Not saved (src/ui/game_flow.gd:20). Dev note in the menu (settings_panel.gd:33). | 8 rows and saving to user://. R1-MENU-D9, R1-SAVE-C14, R1-MENU-U21, R1-MENU-W21. |
| 13 | §10 | Button map and keys: every action a named input; hold R2 Start fight / Start night, tap R2 speed, L1/R1 jump zones, View traits panel, Y tap lock / hold sell; keys R, E lock, hold S, Space start. | PARTIAL | Only 5 input actions: pause, reroll (R, X), lock_shop (L, Y), fight_speed (Tab, RB), sell_unit (S, Delete, Y) (project.godot [input]). | Start fight / Start night / skip / zone jump / traits panel actions, E for lock, Space, hold-to-sell timing. R1-INPUT-T10, R1-INPUT-U8. |
| 14 | §6 | Castle level 2 gives +1 bench slot (10 slots). | MISSING | Bench is a fixed 9 (src/run/run_state.gd:14, 123; src/board/board_geometry.gd:12). | 10th slot from castle level 2. |
| 15 | §6 | Castle level 4 needs "win a run on Normal". | PARTIAL | Counts any win, Story too (src/castle/castle.gd:102-103, 121-122). | Count only Normal or harder wins. R1-RULES-D24. |
| 16 | §6 | Barracks level 3: you pick 1 of 3 guards. | MISSING | Level 2 and 3 run the same code (src/run/run_state.gd:402, 409). | The pick. R1-META-D4, R1-RULES-C18. |
| 17 | §6 | Great Hall level 3: once a run, a dinner with everyone at the table. | MISSING | Only the level text (data/buildings/great_hall.tres, level_texts). | The dinner. R1-META-D4. |
| 18 | §6, §8 | Champion: +15% health and attack, and +1 bond for every night she fights. | PARTIAL | Stats work (src/castle/castle_buys.gd:328-331). No bond code for Champion (src/hangout/bond.gd has none). | +1 bond a night. R1-RULES-D15. |
| 19 | §6 | Banner: one unit gets an extra trait you pick. | PARTIAL | Adds +1 to a trait count with no unit (src/castle/castle_buys.gd:247-248, 334-335). The prep trait list ignores it (src/night/night_state.gd:205-224). | Put it on a unit, show it in prep. Or change the GDD. R1-RULES-D15, R1-HUD-C20. |
| 20 | §6, §8 | Hang Out is in the Great Hall (built for 20 Renown). | PARTIAL | Hang Out works with no Great Hall built (src/hangout/bond.gd:157-164; scenes/day.gd:135-138). | Decide: need the Great Hall, or change the GDD. R1-RULES-D15. |
| 21 | §8, §12 | Favorite moments: marked parts of seen heart scenes you can pick at a Hang Out. | MISSING | Hang Out plays a heart or a short evening only (src/hangout/hangout.gd:253-262). | Marking, picking and playing them. R1-TALK-D2. |
| 22 | §8 | Gallery: replay and skip every scene, Heart 5 opens her portrait in the hall. | MISSING | Title menu has no Gallery (scenes/title.gd:40-45). | The Gallery. R1-MENU-D22. |
| 23 | §8 | Other units (12): each bond step opens a short chat of about 40 words. | PARTIAL | Bond bar of 20 in 2 steps exists (src/hangout/bond.gd:20-21, 46-51). A step opens nothing. | The chats and where they show. R1-TALK-D16. |
| 24 | §8 | Dawn line: a heroine on your board says a line that reacts to last night. | PARTIAL | The advisor's tip reacts (breached, damaged, clean night: data/text/advisor_tips.json keys; src/ui/advisor_tips.gd:32, 46). Not a heroine on the board. | Dawn lines from board heroines. R1-TALK-D13. |
| 25 | §8 | Fight barks: first cast, or elite won, at most one per fight. | MISSING | Nothing. | Barks. R1-TALK-D13. |
| 26 | §5 | Why line in the first heroine's voice when one is on the board. | PARTIAL | Rules for the line are done (src/night/why_line.gd:7-50), one plain voice. | Heroine voice. R1-TALK-D13. |
| 27 | §8, §9 | Talk scenes: painted portrait that blinks, a few expressions, mouth matched to voice (Rhubarb). | MISSING | The evening player shows a still picture or a medallion (src/hangout/evening_player.gd:8, 35-40). | Moving portraits and lip sync. |
| 28 | §8, §10, step 10 | Adult content pack: separate, found on start, setting turns it on or off. | MISSING | Nothing (no loader, no toggle). | Loader and toggle. |
| 29 | §9, §8 | Sound: day and night music (calm and tense), boss theme, stings, ambience, voiced lines, subtitles. | MISSING | No audio files and no audio code in game/ (only the master bus volume, settings_panel.gd:65). | The audio system. Content is in the next table. |
| 30 | §4, §9 | Castle state: Strong / Damaged (cracks, smoke) / Breached (broken wall). | MISSING | One fixed dawn picture (scenes/day.gd:35, art/ui/plates/home.jpg). | 3 states picked from castle health. R1-DAY-D14. |
| 31 | §6, §9 | Dawn view shows last night's damage, tonight's enemy banners in the tree line, mood by night ahead. | MISSING | Same picture every day (scenes/day.gd:35). | Swappable layers. R1-DAY-D14. |
| 32 | §9 | Every action shows its result before you press ("23 → 21 gold", "Knight 3 → 4"). | MISSING | Shop hover shows the trait count now only (src/ui/unit_sheet.gd:209). | Before/after previews. R1-PREP-T11. |
| 33 | §6 | "Ready to buy" lists the building buys you can use today; press a line to buy. | PARTIAL | Shows 3 rows at most, in data order, then "N more on the castle grounds" (scenes/day.gd:5, 202-220). Buys with a pick jump to the castle (day.gd:216). | All usable buys, tonight's first. R1-DAY-D11. |
| 34 | §6 | "Turn to the castle" turns the camera (about 0.6 s). | PARTIAL | It loads another screen (scenes/day.gd:389-390). | The camera turn. |
| 35 | §6 | Ledger: Interest line only with the Bank's Interest. | PARTIAL | Interest line is always shown (scenes/day.gd:192). | Hide it without Interest. R1-DAY-N11. |
| 36 | §6 | Watchtower level 3 shows the whole run. | PARTIAL | Day screen caps it at 4 nights (scenes/day.gd:236). The castle grounds show all (src/castle/castle_grounds.gd:456-466). | Show all on the day screen / map. |
| 37 | §6 | Loan: 15 now, pay back 20 at the next dawn. | PARTIAL | Pays back only what you have, then forgets the rest (src/run/run_state.gd:292-296). | Keep the debt. R1-RULES-C17. |
| 38 | §6, §5 | Train recruit makes a 2-star; selling gives back everything you paid. | PARTIAL | Star-up works (src/castle/castle_buys.gd:259-264) but `paid` stays at the 1-star price. | Fix the refund. R1-RULES-C19. |
| 39 | §6 | Boon pool starts with 12, built from shared effects, e.g. "first unit to fall comes back with 30% health". | PARTIAL | 11 boons (data/boons/*.tres, listed in boons.tres). The "comes back" boon is not there. | 12th boon. |
| 40 | §4, §7 | Run end: Renown earned (with difficulty bonus and build tutorial row) and what it's for. | PARTIAL | Rows for nights, fights, win (scenes/run_end.gd:42-47); total uses the bonus (run_end.gd:53) so the rows don't add up on levels 1-5. "New run" has focus (run_end.gd:89). | Difficulty row, "what it's for", focus on the castle. R1-META-D20, R1-META-W22, R1-META-N20. |
| 41 | §5, §9 | Tally: damage dealt, damage taken, healed / bond gained, every unit. | PARTIAL | Dealt / Taken / Healed tabs (src/ui/unit_sheet.gd:239). Healed reads a field that doesn't exist (unit_sheet.gd:288), max 7 rows. Bond is only on the result panel. | Working Healed, 8-9 rows, bond. R1-FIGHT-C12, R1-HUD-C13. |
| 42 | §9 | No UI sits on the board. | PARTIAL | The result box covers the middle of the board (scenes/night.gd:447-451). | Smaller result banner. R1-HUD-A10, R1-PREP-U22. |
| 43 | §5 | Full name shows in the full unit card. | PARTIAL | Unit sheet shows the short name only; `full_name` is used only by the boon screen (scenes/boon.gd:25). | Full card with the full name. |
| 44 | §5 | Waves: only the budget rule makes enemies stronger. | PARTIAL | Extra rule not in the GDD: +0.7% health and attack per fight from fight 12 (src/night/wave_builder.gd:10-12, 111-116). | Put it in the GDD or drop it. |
| 45 | §6, §15 | Every building level you can buy changes something. | PARTIAL | Gatehouse and War Room levels 2-3 say "Nothing new yet." (data/buildings/gatehouse.tres, war_room.tres) but cost 70/150 and 90/180 Renown. | Effects (GDD has none either). R1-META-D4. |
| 46 | §7, §2 rule 11 | Each castle visit adds one new thing; at most two new things per run. | PARTIAL | Castle levels gate buildings (src/castle/castle.gd:67-76), but every buy of a built building is open at once. | Pacing of what opens. R1-DAY-N11. |
| 47 | §9 | Each enemy type has its own melee and ranged look. | PARTIAL | Painted sets exist for brute, ambusher, caster_staff (art/units/), but every enemy body uses the raider (src/board/unit_art.gd:12, 42-47). | Wire the sets to the types. R1-FIGHT-N17, R1-ART-A2. |
| 48 | §9 | Unit juice: weapon as its own piece that swings, squash, flashes, shakes, dust; spell library with at most 3 big effects. | PARTIAL | Flash and shake (src/board/board_view.gd:769-770), one bolt and one ring for all spells (board_view.gd:756, 898). | Squash, dust, spell library, weapon swing. R1-ANIM-A8, R1-ANIM-A9. |
| 49 | §11 | Data first: economy, difficulty, night modifier rules in data; text in string tables. | PARTIAL | Many numbers are consts in code (src/run/run_state.gd:15-39, src/night/night_state.gd:10-17, src/castle/castle_buys.gd:8-15). Modifiers are matched by id in code (night_state.gd:294-320). UI text is in .gd files. | Move to .tres / string tables. R1-CODE-C24. |
| 50 | §12 | Writing check covers every word on screen. | PARTIAL | tools/writing/check_text.py reads only the JSON text files. | Check .gd and .tres strings too. R1-DOCS-W24. |
| 51 | §5, §6 | Difficulty and Story "stronger / weaker" enemies. | PARTIAL | Only enemy health changes (src/run/run_state.gd:151-159). | Decide if attack changes too (see GDD problems). |
| 52 | §11 | Folder layout `res://data, sim, game, ui, art, audio`. | PARTIAL | Code is in src/core, combat, run, night, castle, hangout, meta, ui. | Update the GDD tree (low). |
| 53 | §1, §8 | Who you are: pulled from your own world and handed a castle. | PARTIAL | No in-game text says so (title only). | One line of story frame. R1-WORDS-W2. |

---

## 3. Content still to make

The system is built (or mostly built). The art, text or voice is not made yet.

| # | GDD section | Content | Now | Still to make |
|---|---|---|---|---|
| 1 | §8, §12 | Heart scenes: 8 heroines x 5 hearts, with favorite moments marked | Every heart plays "[Heart N for Name is being written]" (src/hangout/hangout.gd:258) | 40 scenes, written stories first. R1-TALK-D2, R1-TALK-W1, R1-TALK-C9 |
| 2 | §8 | Run end line per heroine (won and lost) | One hard-coded line for all 8 (scenes/run_end.gd:68) | 16 lines. R1-VOICE-W8, R1-WORDS-N21 |
| 3 | §9 | Painted art for the 12 other units | Stand-ins: idle/strike/cast/hurt recolors (art/units/agnes, celeste, dario, hilde, lira, magda, nell, roland, thalia, tilly, tobin, zara) | 12 painted sets. R1-ART-A1 |
| 4 | §9, step 9 | Enemy bodies (4 types, melee and ranged), 3 bosses, painted wild animals | Raider set for all; brute/ambusher/caster sets made but unused; wolf/boar/bear stand-ins (art/units/README.md) | Boss art (Brannoc, Vex, Malgrave), ranged bodies, animals. R1-ART-A2 |
| 5 | §9 | Spell effect library (fire, frost, light, arrows, shields) | One flat ring and one bolt (src/board/board_view.gd:756, 898) | The library. R1-ANIM-A9 |
| 6 | §9, §12 | Castle grounds painted from the Blender kit, a piece per building | Clay block-out picture (art/castle/yard_empty.jpg); kit tools in tools/castle | Painted render, built buildings showing. R1-ART-A12 |
| 7 | §9 | Dawn plates: clear, rain, smoke, breach; ladders, scars, banners | One picture (art/ui/plates/home.jpg) | The variants. R1-DAY-D14 |
| 8 | §4, §6 | Advisor full figure on the wall for all 8 | Isolde only; others are a round medallion (scenes/day.gd:100-114) | 7 figures. R1-DAY-D18, R1-ART-A5 |
| 9 | §8, §9 | Talk portraits (blink, expressions, mouth shapes) | Isolde and Maren stills (art/ui/plates/) | 8 portrait sets |
| 10 | §8, §12 | Voiced lines (dawn, heart reached, run end, Malgrave) | 9 voices designed (tools/voice/voices.json); tools/voice/lines.csv has only its header | Lines and baked takes |
| 11 | §9 | Music (day, night calm/tense, boss, stings) and ambience | None | All tracks |
| 12 | §5 | Boss lines and boss card text | None (R1-TALK-W20) | Text for Brannoc, Vex, Malgrave |
| 13 | §8 | Short chats for the 12 other units (2 each) | None | 24 chats |
| 14 | §9 | Trait icons: one flat color and a shield icon each | Letter on a colored shield (src/ui/trait_badge.gd) | 7 heraldic icons. R1-ART-A20 |
| 15 | §7 | Tip texts | None | One sentence per tip |
| 16 | §8 | Dawn lines and fight barks per heroine | Only advisor tips (data/text/advisor_tips.json, 23 keys x 8) | Lines per heroine |
| 17 | §1 | Story frame text (you were summoned) | None | A few lines. R1-WORDS-W2 |

---

## 4. Done

| GDD section | Feature | Where |
|---|---|---|
| §4 Night 0 | 3 fights of wild animals (2 Wolves; 2 Wolves + Boar; elite Bear + 2 Wolves), team size 3, 10 gold | src/night/wave_builder.gd:123-135; src/run/run_state.gd:11-15 |
| §4 Night 0 | Animals melee, 25% faster, Boar +25% health | data/enemies/wild_animals.tres, boar.tres |
| §4 Night 0 | No modifiers; pays gold; not in the 50 fights or Renown | src/run/run_state.gd:205-208; src/night/night_state.gd:335-342 |
| §4 Shape | 10 nights, kinds, team sizes 3-8 | src/run/run_state.gd:17-18 |
| §4 Shape | Modifier count per night (none, 1, 2, boss rule) | src/run/run_state.gd:249-276 |
| §4 Shape | Night 5 boss is Brannoc or Vex at random | src/run/run_state.gd:231 |
| §4 Start a run | Pick 1 of 8 advisors, her picture and line | scenes/new_run.gd:1-4, 188 |
| §4 Start a run | One difficulty row, locked levels say how to open | scenes/new_run.gd:146-173; src/meta/profile.gd:211-228 |
| §4 Carry over | Board, bench, stars, gold, castle, Keep tier, run buys, boons carry; night buys end | src/run/run_state.gd:435-445 |
| §4 Gold | Start 10, income 3 + night, +5 / +1 / +3 elite / +8 boss, sell gives all back | src/run/run_state.gd:287; src/night/night_state.gd:12-16, 257-274 |
| §4 Gold | Purse line "Win +6, lose +5" | scenes/night.gd:214 |
| §4 Keep | Tiers 1-4, prices 15/25/40, day only | src/run/run_state.gd:20, 332-343 |
| §4 Castle health | 60, +5 per Walls level | src/run/run_state.gd:16, 26, 304-313 |
| §4 Castle health | Damage = threat alive (+1 from night 6), at least 1; threat 1/2/4; time out is a loss | src/night/night_state.gd:253-254; src/run/run_content.gd:66, 77 |
| §4 Castle health | Walls fix 1/2/3 at dawn, never above max | src/run/run_state.gd:298 |
| §4 Renown | 8 a night, 1 a fight, 30 for a win, +15% per level; lost run keeps it | src/run/run_state.gd:490-494; src/meta/profile.gd:196-204 |
| §4, §10 Saving | Saves after every action; Continue goes back to the same screen and shop | src/ui/game_flow.gd:142-158; src/meta/run_save.gd |
| §10 Saving | A fight in progress replays from its start with the same seed | src/night/night_state.gd:281, 400 |
| §5 Board | Hex board 7 x 8, one unit per hex | src/core/hex.gd |
| §5 Board | Bench of 9 | src/run/run_state.gd:14 |
| §5 Board | Ghost wave in prep matches the fight | src/night/night_state.gd:230-242; tests/unit/test_run.gd:330 |
| §5 Prep | Free new shop each fight, 5 cards, reroll 2, free lock | src/night/night_state.gd:84-108, 390-395 |
| §5 Prep | Buy goes to board if room, else bench | src/night/night_state.gd:124-148 |
| §5 Prep | Sell gives back all; free units sell for 0 | src/night/night_state.gd:151-164; src/run/run_state.gd:428 |
| §5 Prep | Combine 3 → 2-star → 3-star on bench and board; finishing copy with a full bench | src/run/run_state.gd:557-580; src/night/night_state.gd:120-121 |
| §5 Prep | Team size limit | src/night/night_state.gd:181 |
| §5 Stars | Health 1/1.8/3.24, attack and ability 1/1.5/2.25 | src/data/fight_config.gd:41-43 |
| §5 Shop | Odds by Keep tier | src/run/shop_pool.gd:8-13 |
| §5 Shop | Shared copies 11/15/12/10/9 | src/run/shop_pool.gd:6 |
| §5 Units | 20 units (6/5/4/3/2), short and full names, adults | data/units/*.tres; tests/unit/test_data.gd:5, 33 |
| §5 Traits | 7 traits with GDD numbers | data/traits/*.tres; tests/unit/test_data.gd:68 |
| §5 Traits | Each trait has 2 units of cost 1-2; no two share more than 6 | tests/unit/test_data.gd:47, 57 |
| §5 Fight | Targets, hex moves, mana +10 / +5, 20 ticks, 35 / 45 s, Final rush, crit 1.5, caps 80% | src/combat/combat_sim.gd; src/data/fight_config.gd:7-52 |
| §5, §11 Fight | Same seed same result; replay hash and 100 stored fights in CI | tests/unit/test_determinism.gd:21; tests/unit/test_old_sim_fights.gd |
| §5 Fight | Speed x1 / x2 / x0.5 | scenes/night.gd:5, 344-348 |
| §5 Result | Win/loss, gold, castle damage, bond per unit | scenes/night.gd:373-426; src/hangout/bond_line.gd |
| §5 Result | Why line rules (room on board, back line, time, trait 1 more, front line, enemy type, star) | src/night/why_line.gd:7-50 |
| §5 Enemy types | Raiders, Brutes, Casters, Ambushers rules | data/enemies/raiders.tres, brutes.tres, casters.tres, ambushers.tres |
| §5 Enemy types | Melee and ranged body for each cost | data/enemies/melee_1..5.tres, ranged_1..5.tres |
| §5 Waves | 60/40 melee/ranged (Ambushers 40/60) | src/night/wave_builder.gd:80 |
| §5 Elites | +1 star, type rule x2, "!" mark | src/night/wave_builder.gd:94-105; src/board/board_unit_hud.gd:35 |
| §5 Modifiers | The 8 MVP modifiers and their rules | data/run/modifiers/*.tres; src/night/night_state.gd:294-320 |
| §5 Modifiers | Hard nights roll 2 hurts; night 2 never Siege ladders; boss nights none | src/run/run_state.gd:251-267 |
| §5 Bosses | Brannoc charge, Vex vanish, Malgrave guards and shield | src/combat/combat_sim.gd:320-392; tests/unit/test_bosses.gd |
| §5 Bosses | Boss takes 40% of the budget, leads his army | src/night/wave_builder.gd:50-53; src/run/run_state.gd:236-239 |
| §5 Bosses | Night 5 boss gives a pick of 1 of 3 boons | src/night/night_state.gd:343-344; src/run/run_state.gd:611-620; scenes/boon.gd |
| §5 Final stand | Rule: +10 gold, new prep, one more fight; none on level 5 | src/night/night_state.gd:355-368; src/run/run_state.gd:168-169 |
| §5 Waves | Budget 4 + 1.6 x fight, elite x1.15, boss x1.25, nights 1-2 x0.85 | src/night/wave_builder.gd:21-31 |
| §5 Waves | Max enemies = team + 2, leftover buys stars, melee front rows, costly in the middle | src/night/wave_builder.gd:6-9, 47, 71-78, 137-149 |
| §6 Day screen | Day number, 10 shields, night you're on, castle health | scenes/day.gd:174-187 |
| §6 Day screen | Gold and "Gold since last dawn" ledger with Total | scenes/day.gd:189-198 |
| §6 Day screen | Advisor tip, Hang Out button with price, glowing heart | scenes/day.gd:98-150, 277-293 |
| §6 Day screen | Tonight panel: kind, 5 fights, enemy type, modifiers with one line each, team size, Start night | scenes/day.gd:153-171, 226-261 |
| §6 Castle grounds | Click a building to see and buy; Great Hall opens Hang Out | src/castle/castle_grounds.gd:377-427 |
| §6 Castle grounds | Same screen between runs, with Renown | src/castle/castle_grounds.gd:562-680 |
| §6 Castle grounds | Locked buildings show as empty plots with a marker; screen map is clickable | src/castle/castle_grounds.gd:106-120; data/buildings/*.tres (spot, plot) |
| §6 Buys | Night buys rest 1 or 3 nights, "Ready in N nights"; moon / banner marks | src/castle/castle_buys.gd:104-117; src/castle/castle_grounds.gd:686-726 |
| §6 Buys | Run buys cost more each time | src/castle/buy_data.gd:51 |
| §6 Buys | 3rd/4th/5th power buy +5/+10/+15; Keep, Archer's shot, Trader, Loan exempt | src/castle/castle_buys.gd:7-20; data (power = false) |
| §6 Buys | One Camp order a night, then wait 1 | src/castle/castle_buys.gd:108-112, 224-225 |
| §6 Keep | Hire: 3 units (4 from castle level 3), one a copy you own, price +4 then +2, once a night | src/castle/castle_buys.gd:81-88, 267-295; data/buildings/keep.tres |
| §6 Barracks | Free guard: level 1 random 1-cost (2 gold from night 5 or full bench), level 2 copy of 1-2 cost you own | src/run/run_state.gd:395-431 |
| §6 Barracks | Muster: trait +50% in shop, 8/12/16, 3 times | src/run/shop_pool.gd:85-92; data/buildings/barracks.tres |
| §6 Bank | Savings +2 a night, 1/2/3 times by level | src/run/run_state.gd:376-379; data/buildings/bank.tres |
| §6 Bank | Interest +1 per 10 gold, up to 3, once a run | src/run/run_state.gd:371-375 |
| §6 Bank | Loan exists at level 3, wait 2, not on night 10 | data/buildings/bank.tres; src/castle/castle_buys.gd:240-242 |
| §6 Training Field | Drill +6/8/10% attack | data/buildings/training_field.tres; src/castle/castle_buys.gd:320-321 |
| §6 Walls | Repair 5 health for 6, +2 each time | data/buildings/walls.tres; src/castle/castle_buys.gd:237-239 |
| §6 Walls | Boiling oil -8% enemy health | src/castle/castle_buys.gd:332-333 |
| §6 Great Hall | Level 2: first Hang Out each day free | src/hangout/bond.gd:148-153 |
| §6 Kitchens | Feast +6/8/10% health | data/buildings/kitchens.tres |
| §6 Armory | Shield wall +6/9/12 armor on the front row | src/castle/castle_buys.gd:324-325 |
| §6 Watchtower | Scouts 2 / 4 / all nights | src/castle/castle_buys.gd:356-364 |
| §6 Watchtower | Archer's shot removes one enemy (never the boss) from fight 1 | src/castle/castle_buys.gd:344-352 |
| §6 Chapel | Blessing: random / pick of 2 / pick of 3, 10/20/30 | src/castle/castle_buys.gd:169-173; data/buildings/chapel.tres |
| §6 Chapel | Holy water: shield 8% of max health | src/castle/castle_buys.gd:326-327 |
| §6 War Room | Battle plan: +1 team size tonight | src/run/run_state.gd:189-190 |
| §6 Gatehouse | Open the gate (4-cost +4, 5-cost +2, fewer 1-cost), Trader (3 free rerolls) | src/castle/castle_buys.gd:15, 301-311; src/run/run_state.gd:380-381 |
| §6 Boons | A boon never repeats in a run | src/run/run_state.gd:611-615 |
| §6 Castle | Building costs and castle-level gates | data/buildings/*.tres (costs); src/castle/castle.gd:67-86 |
| §6 Castle | Castle levels 60/150/250; level 2 night 4 or 4 runs, level 3 night 7 or 8 runs | src/castle/castle.gd:11-13, 112-127; src/meta/profile.gd:199 |
| §6 Castle | Full castle about 2,540 Renown (data sums to 2,540) | data/buildings/*.tres + castle.gd:11 |
| §6 Difficulty | Levels 1-5 rules; opening rules; +15% Renown | src/run/run_state.gd:151-169, 490-494; src/night/night_state.gd:81; src/castle/castle_buys.gd:222 |
| §6 Difficulty | Story: enemies weaker, +20 castle health, same Renown | src/run/run_state.gd:124-125, 151-153 |
| §8 Heroines | 8 heroines, ages 19+, costs and traits | data/units/*.tres; tests/unit/test_data.gd:33-38 |
| §8 Bond | Saved on the profile, never lost | src/meta/profile.gd:15-16 |
| §8 Bond | +1 per fight won on the board (copies once) | src/hangout/bond.gd:110-131; scenes/night.gd:367 |
| §8 Bond | 40 a run cap, "full for this run" | src/hangout/bond.gd:14, 78-86; src/hangout/hangout.gd:215 |
| §8 Bond | Heroine 100 in 5 hearts; others 20 in 2 steps | src/hangout/bond.gd:15-21 |
| §8 Hearts | A heart waits for a Hang Out, glows on the day screen, stays between runs | src/hangout/bond.gd:71-105; scenes/day.gd:280-290 |
| §6, §8 Hang Out | 3 gold, 5 for the next, once per unit a day, +6 bond; works for heroines you don't own | src/hangout/bond.gd:22-24, 143-185 |
| §8, §12 | Short evenings: shared pool of 12 with her name | data/text/short_evenings.json; src/hangout/short_evenings.gd |
| §8 | House color on her bond bar and evening light | src/hangout/hangout.gd:369; src/hangout/evening_player.gd:40 |
| §9 Board | Painted board | art/board/board.jpg |
| §9 Board | Game draws rings (blue / red), health and mana bars, stars | src/board/unit_art.gd:136-141; src/board/board_unit_hud.gd |
| §9 Units | 8 heroines painted with front/back poses | art/units/<heroine>/frames.json |
| §9 UI look | Period look: oak, parchment, wax seals, ribbons, medallions | src/ui/period.gd, wax_seal.gd, ribbon.gd, portrait.gd |
| §9 UI | Traits left, shop and gold bottom, unit sheet right, tally in fights | scenes/night.gd:44-56, 102-164 |
| §9 UI | Prices are a number with a coin | src/ui/coin.gd |
| §10 | Pause menu on Start / Esc on every screen but the title | src/ui/game_flow.gd:181; scenes/pause_menu.gd |
| §11 | Fight sim apart from the screen: fixed tick, PCG32, per mille, headless | src/combat/combat_sim.gd:1-10; src/core/pcg32.gd, fixed_math.gd |
| §12 | Pipelines in the repo with how-to docs | tools/units/HEROES_JOB.md; docs/castle-kit.md; docs/voice.md |

---

## 5. Later (per GDD)

Not counted above. GDD section 15 (1.0) and section 16 (after 1.0):

- §15 Traits in 1.0: 33 units, 10 traits, Royal Guard and Flame to 2/4/6, Wildwood (rename of Elven), Free Company,
  Rogue, Duelist, "showing a 6", 1.0 trait rules, 1.0 shop odds, the 1.0 trait balance tests. (Note: the sim
  already has a Rogue role and Rogue jumps, src/data/unit_data.gd:6 and src/combat/combat_sim.gd `_rogue_jumps`.)
- §15 Night modifiers in 1.0: 23 modifiers, Help / Twist / Hurt kinds with badge shapes, pick rules (no repeat,
  heavy Hurt + Twist on hard nights), heroine nights, Read the signs, "how a new player meets them", Tonight panel
  "For you" line, weather setting, difficulty level 4 change, modifier balance tests. (R1-RULES-D17 and
  R1-DAY-D18 suggest bringing some forward.)
- §14 step 9: 33 units of art for 1.0.
- §16: Barricade, Wager, Dare, +1 team size run buy, more enemy types and bosses, weekly seeded run, trait step 8,
  Greywall Militia, Hunter, Herald.

## 6. GDD problems

1. **What is MVP is unclear.** §15 says sections 1-14 are the MVP, built in steps 1-7. But §14 builds heroines,
   bond, hearts, Gallery, Hang Out and Champion in step 8, sound in step 9, and settings and the adult pack in step
   10. So §8, §9 (sound) and §10 (settings) are in the "MVP" sections but are built after the MVP.
2. **Tally has two definitions.** §5: damage dealt, damage taken, bond gained. §9: damage dealt, taken and healed.
3. **Hire is marked 🚩 run buy** ("lasts the rest of the run"), but it's a one-off buy, once a night. Repair has
   no mark at all.
4. **Power buy is vague.** "Most buys make your army stronger" plus a list of 4 that don't count. By that list,
   Repair, Savings, Interest, Muster, Hire and Blessing are power buys and raise the surcharge, though they don't
   make the army stronger for the night.
5. **Missing level effects.** §6 gives nothing for Gatehouse and War Room levels 2-3 (they cost 70/150 and
   90/180 Renown), or for Archer's shot by level. Barracks level 3 vs 2 is clear, but Great Hall level 3 "dinner"
   has no rule for what it does. (R1-DOCS-D25)
6. **Does Hang Out need the Great Hall?** §6 sells Hang Out in the Great Hall (20 Renown), but §4 puts the
   advisor's Hang Out button on the day screen, and §8 says a 4-5 cost heroine is "never out of reach".
7. **Hang Out "with one unit" (§6) vs heroine-only (§8).** §6 says "Spend the evening with one unit"; §8 only
   describes heroine evenings, and the other units' reward is a chat from bond steps.
8. **§7 step 5 says "about four buys are open"** after the build tutorial, but Keep, Barracks, Bank and Training
   Field sell six (Upgrade Keep, Hire, Muster, Savings, Interest, Drill).
9. **"Enemies 20% weaker / +5% stronger"** (§6) doesn't say which stats. The game changes health only.
10. **§10 Settings list misses "wait for a press"**, which §5 calls a setting.
11. **§3 "night: five fights"** but night 0 has 3. **§5 "elite: one star higher than its budget buys"** but night
    0's Bear has no budget and stays 1-star.
12. **§5 "The 8 cut units stay in the data, unused"**: which data? They are in reference/balance, not in
    game/data/units.
13. **§9 "Each weapon is its own piece so it can swing"** doesn't match the painted pose method the same section
    describes (whole painted poses per frame).
14. **§4 pacing "about an hour"** counts 50 fights at a minute each, not 53 fights and 53 preps. (R1-DOCS-D25)
15. **§11 folder tree** (res://data, sim, game, ui, audio) doesn't match the repo (game/src/combat, run, night,
    castle, hangout, meta, ui).
16. **§6 "The pool starts with 12" boons**: "starts" hints that it grows, but no rule says how.
17. **Rule 11 "two new things at most per run"** has no rule for how a run hides the rest; only castle levels
    gate buildings.
18. **The game has a rule the GDD doesn't**: enemies get +0.7% health and attack per fight from fight 12
    (src/night/wave_builder.gd:10-12). The GDD says only the budget makes enemies stronger.
