# eroticTFTlikeGame: Game Design Document

GDD v1.9 · 17 Dec 2026 · Working title

**The hook (shown on the partner pick, the first refund beat and night end card of each run, and the run end screen):** "Your army is gone at dawn. She stays."

Every number is a starting number. Each has a test in §12. If a test fails, we change the number, not the design. Numbers marked *(sweep)* are starting values that the tuning order (§8c) sets; their pass bands are fixed.

**One source of truth.** The game data is the source for every number. A CI check fails if a number in a marked GDD table differs from the data.

## 1. Pitch

A castle is under attack. It plays like **Teamfight Tactics in League of Legends**, with days, a castle that grows and romance around it. **Every night**, enemies attack your castle in waves. You build an army from scratch, TFT-style: buy units, place them, find the team that beats tonight's enemies. Each lost fight costs castle health, your life bar. **Every day**, you spend gold on the castle: buildings, hiring a unit for tonight, and hanging out with your units. Survive 4 nights to win the run. **Between runs** you spend Unlock Points on Castle Works upgrades, relics and starting perks, so runs get easier over time and harder levels open up.

You always fight with **the same 20 units**, your Company. They never change between runs.

Adult layer: every unit has a bond bar that fills when you win fights with it. 8 units are romance options with hearts and scenes. You pick one as your partner each run. She stays with you every night.

Look: a painted 2D field (your wall and gate at the bottom, raiders come from the forest at the top), 2D puppet units made from the same paintings as their cards, a painted day hub, and a Heraldry UI made of banners, shields, pennants and wax seals (§9, §9a).

## 2. Design rules

1. **Choices, not reflexes.** The fun is in gold, placement and synergies.
2. **Every night is a new puzzle.** Your army resets, a new Night Effect and enemy type roll, and you build a new team from the same 20 units.
3. **Day and night share one gold.** Spending more on units tonight means fewer buildings tomorrow, and the other way round.
4. **Your castle is your life.** Lose fights and it falls.
5. **Every run gives progress.** Losing still gives Unlock Points and still grows relationships.
6. **The adult layer is a reward for playing.** Scenes come from relationships and progress, never from difficulty.
7. **Solo-dev size.** Data-driven content, generated waves, shared ability effects, AI art.
8. **Same 20 units every run.** Unlock Points never add units. They buy Castle Works upgrades, relics and perks. The units and their numbers never change between runs.
9. **Every gold spend has a real use.** No day plan is a trap, and "spend nothing" is never the best plan.
10. **Your favorite heroine is never the hard mode.** Every partner wins within the D23 band of the median partner (§7).
11. **Max 2 new things per run** (D45). Button prompts (like "Hold R2: skip") don't count.
12. **System freeze.** The gameplay systems are the ones in this GDD. A new system later needs a cut of equal effort in the same part (night, day, romance, meta).

## 3. Run structure

**A run = 4 nights, with a day before each night.** Fights per night: 6 / 7 / 7 / 8 (28 in total).
- The last fight of each night is a **big fight**: an elite on nights 1 and 3, a **boss** on nights 2 and 4.
- Beat the night 4 boss to win the run.

**Time (target about 40 min, first run up to 50 min):**

| Part | Time | Notes |
|---|---|---|
| Day | about 2 min × 3 on run 1, × 4 after | no timer; no day 1 on run 1 |
| Fight prep (shop, placing units) | 75 s for the first fight of a night, 35 s after | soft timer, never forced, hidden on run 1, hold R2 = Start Fight |
| Fight | 20–25 s | max 35 s (boss 45 s); from 25 s every hit deals +50% (Final rush, §4); tap R2 cycles fight speed (×1 → ×2 → ×0.5; ×2 is the default from run 2); hold R2 = skip to result (from run 2, §4) |
| Per fight | about 65 s | 28 fights ≈ 30 min |
| End of night (bench sold, pick a relic, "Run saved") | 20 s × 4 | |

Scenes are extra time. They are optional, skippable and can be replayed from the Gallery.

**If nights run long:** if the run's average night takes over 9 min (new players over 10 min), or any night takes over 10.5 min (D1, checked at the human gate, §11), prep timers get shorter and ×2 speed becomes the default from run 1 night 2. Fights stay 6/7/7/8.

**Flow:** the fight result shows for its result time (§4) and moves on by itself. ×2 speed is remembered. Every prep action takes at most 2 button presses (button presses, not cursor moves). The run saves after every prep action (buy, sell, reroll, move, lock, Level Up) with the shop stream state. **Quit to Menu**, a Steam Deck sleep or a crash goes back to the same prep with the same shop, board and gold; a fight in progress replays from its start with the same board. **After each night's relic pick:** "Run saved. Good place to stop." [Next Day] [Quit to Menu].

### Gold (the only currency)
- **Start of run:** 20 gold (+5 with Reserve, §6). On run 1 there is no day 1, so the start gold goes into night 1.
- **Night pay:** +8 gold at the start of each night (+11 with Treasury level 1, +14 with level 2; +1 per Tithe rank, §6).
- **After every fight:** +5 gold, +2 more if you won.
- **Night survived:** +5 gold. **Boss beaten:** +5 gold. **Bounty won:** +8 gold.
- **Night end:** units on your bench sell for what you paid ("Bench sold: +Xg"). A Hired 2★ sells for 3 × its cost.
- **War Chest.** At Start Night on days 1-3 you carry **at most 25 gold** into the night *(sweep 20 / 25 / 30)*. Day 4 has no cap *(sweep: day-4 cap off / on; it stays off only if D3 and D33 pass)*. This is automatic, nothing to press. The rest stays in the castle coffers and is back in your purse at the next dawn. Night pay, fight gold and the night-end bench refund come on top.
  - The day purse always shows the cap on days 1-3: "◉37 · ◉12 stays home" (the second number only when over 25).
  - Start Night (days 1-3): "Carry ◉25 → tonight +◉8 pay · ◉12 stays home". **Day 4:** "Carry ◉37 → tonight +◉8 pay". If the day-4 cap is on, the day-4 seal asks once: "◉12 stays home and is lost after tonight. A Start Night · B Back to the hub."
  - Gold left at run end is lost. Gold never gives Unlock Points.
  - It is still one gold and one purse. The coffers are not a second currency.
- **Gold log:** the event log records every gold change with its source (start gold, perk gold, night pay, fight, win, night, boss, Bounty, final-boss retry +10, Midnight Bonus, event gold, empty relic pick +5, sell, bench sold, buy, reroll, Level Up, each day-shop line). Bench refunds and sells count as negative "Spent at night". Check: start gold + gold in − gold spent = gold now. On the run-end screen, gold in / out and its split (Gold in / Spent at night / Spent in the day) are behind "More".

**Inside a night:**

| | Rule |
|---|---|
| Start | Empty board. Your partner goes on the bench first, then a Hired unit. They auto-place on the board if there is room (formation memory, §4). The shop sells only your 20 units (§4). |
| Level | `start level + floor((fight − 1) / 2) + bonus levels`, max 8. |
| Start level | Base start level by night: **3 / 4 / 5 / 5**. +1 per Barracks level, +1 with Veteran (nights 1 and 2), +1 with the Travelling Merchant. **Every start-level cap is 7.** |
| Level Up | Priced, from run 2 (§4): 2 × current level. Max 1 a prep on runs 2-3, max 2 a prep from run 4. Off on run 1. |
| Shop | Free new shop before each fight. Reroll ◉2 (◉3 from difficulty Level 3, §6). Lock is free. |
| Midnight | After fight `ceil(F / 2)` (fight 3 or 4) you get a random **Midnight Bonus** (§4). |
| End of night | The night ends when the last fight is done. You can't buy after that. **Bench units sell for what you paid (a Hired 2★ for 3 × cost). Board units leave for 0. Free and Refugee units give 0.** Combined units follow the sell rule in §4. The screen shows "Bench sold: +Xg". Level and Level Up reset. Your gold stays. |

**Refund beat (code and grade only):** at night end every non-partner unit walks out of the gate as the refund ticks up, and their pennants drop. Your partner stands on her hex or bench slot (she stands back up first if she fell), in her win pose if the last fight was won, else her idle pose. The camera pushes in 8% on her over 0.4 s (code only; reduced motion: no push). The night grade moves to dawn; her banner is the last one on the wall. The first refund beat of a run lasts 1.5 s (0.75 s at ×2) and shows the hook line once ("Your army is gone at dawn. She stays."); it then holds on her until the hook line's reading time ends (§10), and the hook line stays on the night end card. The first A skips the beat, the second closes the line. The refund beat ignores A for its first 0.4 s, like choice screens (§4). Later refund beats in the same run play at half length. Reduced motion: they fade.

**What carries over between nights:** castle health, gold, buildings, relics, your partner (stars set by night number), bond points, the chosen partner perk.

**Castle health: 40** (+5 per Walls rank, §6; Assist adds +20 or +40, §6). It is your life bar, like player health in TFT. At 0 the run is over.

**Castle states** (by % of max castle health, % = health × 100 ÷ max rounded down, so Assist, Walls, Level 2 and Fortified all work):

| State | Castle health | Shown |
|---|---|---|
| Strong | 75% or more | clean walls |
| Damaged | under 75% and above 37% | scar overlay 1 |
| Breached | 37% or less | scar overlay 2 |

The state shows on the day castle, the castle shield and dawn card row 3.
- **Breach:** while Breached at dawn, the first Heal Castle that day costs **◉3 and heals +8** at every difficulty level, and your partner is **Rested tonight for free** (her Hang Out row says "Rested: free tonight (Breach)"; a partner Hang Out that day still gives +6 bond). Her dawn line uses the Breached line (§7). The castle state is set at night end, before Chapel healing. Breach help stays all day.
- Tests: Breach adds +2 to +6 run points for B2; D37 stays ≤ 10%; a bot that throws fights to reach Breach never beats B2 playing to win.

**Losing a fight costs castle health** (running out of time also counts as a loss):
`Damage = night base + threat of enemies still alive`, minimum 1.
- Night base by night: **1 / 2 / 3 / 4** *(sweep, D106)*. Threat: normal enemy 1, elite 2, boss 4.
- Losing the **big fight** costs `2 × night base + threat`. With Bounty on: +3 more.
- Prep always shows what is at stake: "If you lose: up to −X".

Examples: night 1, fight 3, lost with 3 normal enemies alive = 4. Night 3, fight 5, 4 normal enemies alive = 3 + 4 = 7. Night 4 boss lost, boss + 3 normal enemies alive = 8 + 4 + 3 = 15.

**The final boss can be retried.** If you lose the night 4 boss and the castle is still standing, you take the damage, get +10 gold, and fight a new version of the boss fight after a new prep. Other big fights can't be retried. Level 5 turns the retry off (§6).

**Bounty (from run 4, off by default).** Before the big fight of nights 1-3, a Bounty pennant sits in prep right of the board, under the castle shield (x 1080-1275, y 100-130; on that prep the side panel starts at y 134). It reads "Bounty · off" or "Bounty · on"; its help line says "Harder big fight · win +◉8 and a relic". D-pad up from the enemy ghosts reaches it, and on that prep it is also a stop in the L1/R1 zone cycle (shop → bench → field → Bounty); A flips it. The ghosts and "If you lose: up to −X" update at once. It locks at Start Fight. The night-2 boss intro card shows its state ("Bounty: off · change it in prep").
- On: enemy budget × 1.35. Win: +8 gold and pick 1 of 2 extra relics (Collector doesn't add a choice to this pick). Loss: +3 castle damage.
- The next-wave preview shows the Bounty wave.
- Kept out of the main balance grid.

**Enemy strength.** Each wave has a budget in gold value (1★ = cost, 2★ = 3 × cost, 3★ = 9 × cost).
`Budget(N, f) = (8f − 4 + 6(N − 1)f) × night tune`, night tune by night **0.50 / 1.20 / 1.18 / 1.08**. Elite fights ×1. The table is generated from the data and checked in CI.

**Budget order:** table number → + partner → × Bounty, difficulty and Assist. The boss uses 40% of the final budget; its extra power is `sqrt(share / 5) × boss_power_pm` (460, tuned so bosses beaten is 60-70%, D9).

- Max enemies = planned level + 2. **Planned level = the night's base start level (3/4/5/5) + floor((f − 1) / 2).** No Barracks, Veteran, events or Level Up. Left-over budget makes enemies stronger (more stars).
- A fight's final budget = (table number **+** your partner's value (3 at 1★, 9 at 2★; she is 2★ from her `partner_2star_night`, default night 3, one night earlier with Sworn Shield)) **×** Bounty (1.35) **×** difficulty (§6) **×** Assist enemy strength (§6).
- Elites: the big fight on nights 1 and 3, plus 1 elite in fight `ceil(F / 2) + 1` from night 2. An elite is an enemy at +1 star over what its budget buys (max 3★), with the "!" pennant, and it has tonight's enemy-type rule ×2 (§4; on run 1, night 1's elite has the normal rule ×1). ×2 means every number of the rule counts twice (Raiders +40% attack speed and +40% damage for 5 s; Engineers +40 armor, −20% attack speed; Shieldwall 40% less ability damage); an Ambusher elite's first second after its jump deals double damage.
- **3 bosses:** night 2 picks 1 of 2 at random (**Brannoc the Ram** or **Vex the Night Hunter**), night 4 is always **Lord Malgrave**, the enemy leader, himself. Each has one signature rule (§4).
- Budget numbers round half up. Everything else rounds down.

**Waves are generated, not hand-made.** Each night's waves are made at dawn from the night seed, and made again if an Envoy reroll or an Assist change alters the inputs, so the preview and the real fight always match.

**PvE only for 1.0.** Async PvP maybe after launch.

## 4. Night: the autobattler

**Board (plain TFT, like in League):** hex grid, 7 wide × 4 deep on your side. Enemies start on the other side. Bench: 9 slots. Only units are on the board: no castle pieces. 1 unit per hex. Prep always shows the next wave as ghost units, with threat icons and "If you lose: up to −X". The screen layout is below ("Prep screen layout") and the look is in §9a.

**Controls: one button map (controller; mouse/keyboard does the same).** Never changed per screen. Every input is a named `InputMap` action. No "Xg" text anywhere: every price uses the coin glyph ◉.

| Button | Prep: shop | Prep: bench and field | Fight | Hub (day) | Talk scenes and letters | Cards, menus, Gallery |
|---|---|---|---|---|---|---|
| D-pad / left stick | move cursor | move one hex (up/down: nearest hex in the next row, ties go right; stick snaps to the 6 hex directions) | look around | move between places | move between replies | move |
| A | tap: buy (fires on release; Auto-place puts it on the field if there is room, else the bench); hold: buy and carry | pick up / place | — | buy the focused pennant | next line / pick reply | confirm |
| B | cancel | cancel / put back | — | undo (see §5) | leave | back / close |
| X | reroll (price from data) | reroll (price from data) | — | — | Auto | — |
| Y | tap: lock shop (fires on release) | hold Y: sell (price shown) | — | — | hold Y: Skip | — |
| L1 / R1 | cycle zones: shop → bench → field (→ Bounty pennant on its prep, §3); while carrying: next free hex for its role (if none, the nearest free hex of any row, then the first free bench slot) | same | — | switch tab (Castle / Units) | Talk: L1 Log · Letter tray: L1 / R1 turn the page | switch page |
| L2 | Level Up (pull past the trigger threshold, §10) | Level Up (pull past the trigger threshold, §10) | — | — | — | — |
| Hold R2 | Start Fight | Start Fight | skip to result (from run 2) | Start Night | — | — |
| R2 (tap) | — | — | cycles fight speed ×1 → ×2 → ×0.5 (fires on release, so starting a hold never flips speed) | — | — | — |
| View | 1st press: traits panel; 2nd press: Shop chance; 3rd press or B: close | same | traits panel | traits panel | — | — |
| Start | pause menu, always | same | pause (board can't change) | pause menu | pause menu | pause menu |
| L3 (shortcut) | full unit card | full unit card | full unit card | full unit card | — | — |
| R3 (shortcut) | Shop chance panel | Shop chance panel | — | — | — | — |
| Right stick | scroll side panel | scroll side panel | — | Units tab: jump 5 rows; Castle tab: scroll | scroll log | scroll |

- Fight result screen: A next · B or Start pause · Y Tally · R2 nothing.
- Hub tabs: **Castle** (castle health, Heal Castle, buildings) and **Units** (Hire, Hang Out, bonds; Hire shows "—" for 3-5 cost units (a 3-cost shows its price with Hiring Sergeant)).
- Choice cards (relics, perks, replies) start focus on the leftmost choice.
- Stick clicks are only shortcuts. No stick click is needed for anything in the default map (One hand presets use a stick click for their radial).
- A hold or tap only counts if the button was pressed on this screen.
- A **side panel** always shows the unit under the cursor: stats, traits, bond bar.
- "2 presses" means button presses, not cursor moves.
- Dropping a unit on a taken hex swaps the two units. Your partner never goes to the shop.
- **Fight speed:** the Night ribbon shows the fight speed as a 20 px tag ("×2"). Each tap of R2 shows the new speed in the help line for its reading time.
- Keyboard and mouse: left-click = A, right-click = B, R = Reroll, Space = R2 everywhere (tap: cycle speed; hold: Start Fight / Start Night / skip), Q / W = L1 / R1 (zone cycle), C = Shop chance, F = Level Up, Tab = traits, E = Lock, hold S = Sell, T = Tally, Esc = pause. Arrow keys = D-pad (the mouse also moves the cursor), Enter = A, Backspace = B. In talk scenes and letters: Enter = next line or pick the reply, the A key = Auto, hold S = Skip, L = Log, Backspace = leave.

**Holds (one rule):** one hold time setting (0.3-1.0 s, default 0.5 s) covers Sell, Start Fight, Start Night and Skip. Hold A is 0.7× of it (default 0.35 s). Tap A fires on release. With holds off (press-twice mode or a One hand preset, §10), each hold becomes "press twice within the press-twice window" (§10). In press-twice mode, on a shop card a single A buys at once as Auto-place says; a second A on the same shop slot within the press-twice window picks up the unit just bought and carries it (if that buy made a 2★ or 3★, the combined unit is picked up). In press-twice mode the fight's speed toggle fires when the press-twice window ends with no second R2. Button words in tips and the help line follow the mode: "Hold Y: sell" becomes "Y twice: sell". **Tap Y = Lock only while focus is in the shop**; on the bench or field, Y does nothing on tap and sells on hold.

**Prep screen layout (1280×800, 100% = Steam Deck)**

| Zone | Where | What |
|---|---|---|
| Top band | y 0-70 | Left: run track (4 night shields). Middle: Night ribbon "Night 2 · Fight 3 of 7" (plain digits). Right: castle shield (castle health as a big number on red, with "If you lose: up to -6" under it). The castle shield is top-right on every in-run screen (prep, fight, result, hub, night end, run cards); not on talk scenes, letters, title, Gallery, Roll of Arms, partner pick or Settings. |
| Help line | y 70-96 | One sentence about the focused thing, always on. In runs 1-3 it is the button legend too (later a setting, §10). |
| Field | the whole screen, y 0-800 | The field plate is painted for the whole screen; the HUD sits on top of it. **Board:** 7 columns in x 200-1000; 8 evenly spaced rows of unit feet: enemy rows y 244 / 285 / 326 / 367, your rows y 408 / 449 / 490 / 531. Units scale from 0.8× on the top row up to 1.0× from y 408 down. Plates are max 24 px tall. Check: the tallest unit (140 px, with partner arms) on the top row tops out at 244 − 112 − 24 = y 108, below the help line (y 96). Bosses are capped at 150 px (120 px on the top row, top at y 100). Rows overlap, so the rule is: **no plate covers another plate, and every head is at least half visible** (plates and heads, not bodies). The 8 vs 10 fixture puts the tallest heroine and a boss on the top row and checks this. **Forest edge** y 96-200. During prep the next wave stands as 50% grey ghosts on the enemy hexes where it will start, each with its enemy charge; D-pad up from your top row reaches them (name, health, stars, one-line rule). **Living wall** y 540-650 with the gate at x 560-720 (never covered). Tonight's house banners hang as 24 px arms-only pennants in the strip y 548-572, above the bench units. Pennants are 40 px wide, max 8 (one per unit on your field with house arms or Step 2), 4 each side of the gate, left to right by field position. Below the wall (y 650-800) the plate shows the wall foot and the yard; the shop tray covers it in prep. The calm stage is the board plus 20 px around it (x 180-1020, y 200-550), the same in §9. **The field, board and bench never move or change size between prep and fight.** |
| Trait column | x 0-180, y 96-530 | Over the field's left edge (outside the calm stage). Max 6 trait banners from one rod, active first, then the closest to the next step, each "charge · Knight · 3 / 4". Trait banners use short names at 20 px (Knight, Archer, Mage, Cleric, Guard, Flame, Elven); the full name is in the help line. Inactive ones at the bottom in sable with a linen outline. More: "+N more" (View opens the full list). Under the banner it counts for: your partner's heart task (field units only), "♥ Isolde: 2 / 3 Knights", and her ask (from run 3): "♥ Isolde asks: win with me in the front row · 0 / 1". The heart-task and ask lines wrap to max 3 lines of 16 px, with the count ("0 / 1") at 20 px; on focus the full line shows in the help line at 20 px. |
| Side panel | x 1000-1280, y 96-530 | The unit card (stats, ability, traits, bond). Slides in after the cursor rests 0.3 s on a unit, at every text size; closed it is a 24 px tab. In look mode during the fight it shows the unit under the cursor. |
| Bench | y 572-650, on the wall walk | 9 slots of 84 px in two runs either side of the gate: slots 1-4 at x 216-552, slots 5-9 at x 728-1148. Bench units are drawn at 55% (max 77 px tall, so they fit the 78 px slot and never reach the back-row hexes). Focus moves across the gate gap from slot 4 to slot 5 in one press; bench slots get no focus lift, like field hexes. The 10th temp slot (x 128-212, 84 px) shows dashed red only when used. "On field 4 / 5" shield at x 1150-1270. |
| Shop tray | y 660-800 | Fixed x ranges. **Purse** x 0-200: gold (52 px), then income on two short lines: "Lose +◉5" / "Win +◉7" (Bounty fight: "Win +◉15"). **Level block** x 200-310: "Level 5", 2 pips, and the odds strip: 5 squares of 20 px, each with its number (0-99) under it, sable on linen, 20 px, no % sign (read from the same data the shop uses). "+1 level after 2 fights" and "Odds: your chance for each cost" are in its help line. **Cards** x 310-1000: 5 shop cards of 132 px (top at y 670, so a 6 px focus lift never touches the bench). Card: top-left cost shield with a 22 px numeral; top-right ★★ or ▲; art; name strip 18 px (24 px at Text size 125-150%) with the unit's `short_name` from data (max 10 characters, e.g. "Kes", "Roland", "Astrid") at 16 px, or 20 px at Text size 125-150%; a back tag ("Back") on last night's units in the first shop; trait charges (max 3); 9 copy pips on the bottom edge; the rose ribbon is the card edge. **Pennants** x 1000-1160, stacked: "X Reroll · ◉2", "Y Lock", "L2 Level 6 · ◉10" with uses left as pips. **Start Fight seal** x 1165-1275 (hold R2), with the soft prep timer as a ring around it. Prices are read from data (free rerolls: "X Reroll · Free ×2", which fits the 160 px pennant; "◉1" Haggler, Tactician's half price); "Used" / "Max level" grey the Level Up pennant. If a field slot is free and a unit waits on the bench, the seal shows a small linen "1 empty" tag and the help line says "1 field slot empty · hold R2 to start anyway" (it does not block). |

- **16:9 and other screens:** the layout scales to the screen height. Extra width is painted field, never HUD. So the field plates, the wall layer, the hub and the title are painted 1440 px wide (16:9 at 800 px tall), with the 1280 px safe area in the middle.
- **Run 1 prep** hides Level Up, the timer and the odds strip (D45). It shows only gold, shop, Reroll, traits, castle, bench and Start Fight.
- **During the fight** the shop tray drops to a 40 px strip (gold, level) and the painted wall foot and yard show above it. Board, bench and gate stay where they are.
- Each zone shows its name as a small pennant at its left end while it has focus ("Shop", "Bench", "Field"). The word is always "field" for the board, on every screen.
- Text you decide with in prep (gold, prices, odds digits, trait "3 / 4", castle number, "If you lose") is at least 20 px. 16 px is only for names, flavor and the heart-task and ask lines (their count is 20 px, and the full line shows in the help line at 20 px on focus).

**Buying and placing (controller):** tap A on a shop card = buy. With Auto-place on, the unit goes on the field if there is room (formation memory, then auto-place), else the bench; with Auto-place off, the bench. Focus stays in the shop. **Hold A (fill ring) = buy and carry:** the unit is in your hand and the cursor jumps to the first free hex for its role (front row for melee, back row for ranged); A drops it. So buy and place is 1 press with Auto-place, 2 with hold A. If the field is full ("On field 5 / 5") the unit goes to the bench. If the bench is full it goes to the 10th temp slot; if that is taken, the buy is blocked ("Bench full. Sell a unit first.") and no gold is taken. While carrying, only the D-pad, L1/R1 (jump to the next free hex for its role), A (drop), B (put back) and hold Y (sell) work; other buttons do nothing. D-pad down from the board's bottom row goes to the bench, then to the shop. L1/R1 jump zones; each zone remembers its cursor spot.

**While carrying a unit:** D-pad moves over legal hexes and bench slots (a ghost shows where it lands and the "+1 / −1" trait preview); A drops; B puts it back; hold Y sells it.

**Where focus goes (checked by test, §8):**

| Event | Focus goes to |
|---|---|
| Buy to bench | stays on the same shop slot (empty slot shows "Sold") |
| Buy and carry, then drop | the placed unit |
| Sell (hold Y) | the next unit in that row, or the nearest slot |
| Combine | the new 2★/3★ unit |
| Reroll / Lock | stays on the pennant |
| Fight starts | the board in look mode (D-pad moves between units, side panel shows) |
| Fight ends | the result |
| Back to prep | the shop slot used last |
| A panel opens | focus stays inside it; B closes it and returns focus to what opened it |
| Mouse moves | the same focus follows the mouse; pad glyphs come back on the first pad press |

Press budget: reroll 1, lock 1, Level Up 1, buy 1, buy and carry then place 2, bench to field 2, sell 1 hold, Start Fight 1 hold.

**Focus on the board:** a stitched gold hex outline plus the unit's foot ring brightens; no lift or scale on the board. On shop cards the lift is 6 px (so it never touches the bench).

**Preview before you press:** every action with a cost or a system effect shows its result on focus: gold "◉23 → ◉21", traits "+1" ghost charge on each banner it raises and "→ 4" when it reaches a new step, a "★★" pennant on a card that would make a 2★, castle "Heal 18 → 24", bond "Heart 2 · 44 → 50 / 100". Holding a unit over the board or bench shows the same "+1 / −1" on the trait banners. A card that would make a 2★/3★ shakes once (120 ms) with a chime when it enters the shop, never again on focus. Each shop card shows 9 copy pips in 3 groups of 3 (one group = one 2★), so "2 of 3" and "6 of 9" read at a glance. The trait column shows max 6 rows: active traits first, then the closest to the next step.

Each unit has one `role` in data: melee (range 1) or ranged. Role stats come from its first listed class. Cleric-only units are ranged, at range 2 and health ×0.9 (Ambushers still skip them: they jump range 3+). Auto-place and formation memory use `role`, not class: ranged Royal Guard units (Nell, Wren, Elodie, Agnes) and Greta (Archer first) go to the back row.

**Formation memory:** in the first prep of each night, auto-place first tries the hex where last night's final board had a unit of the same `role` group (Knight / melee Royal Guard / other melee / ranged), nearest cost first; then the normal auto-place rules (below). Check: the cursor path from B2's first-prep buys to their hexes is ≤ 15 D-pad steps (computed from hex distance).

**How a fight works (like TFT):**
- Every unit, yours and the enemy's, walks to the nearest enemy unit and attacks it. There is nothing else to hit.
- **Target:** the nearest enemy unit in range; if none, the nearest enemy unit by steps. Ties: shortest distance, then lowest id.
- **Moving:** **BFS** on the hex grid from your hex to the closest free hex next to the target, and take its first step. **Fixed neighbor order** everywhere: E, NE, NW, W, SW, SE, so paths are the same on every PC. With no path, go for the nearest enemy unit you can reach (fewest steps over free hexes; ties: lowest id).
- 1 unit per hex. **If the next hex is taken, wait a tick.** A unit that has waited 10 ticks steps to the free neighbor hex that is not farther from its target, by the same order. If two units want the same hex in the same tick, the lower id moves and the other waits a tick.
- The fight ends when one side has no units left. At the time limit it is a loss. A tie on the same tick counts as a win (§8a).
- **Final rush:** from 25 s into the fight (tick 500) every hit deals +50%, burn included. The field grade turns red and the Night ribbon reads "Final rush: all hits +50%". Reduced motion: ribbon text only.

**Skip to result (from run 2):** in a fight, **hold R2** = the sim finishes the fight and shows the result. It still gives bond, ask progress and "♥ She saw that.". Same seed, same result (replay hash test). On a boss you meet for the first time the hint reads "Watch this one" and skip is off (with any Assist on, skip works on a first-time boss too). Taught by a help-line prompt in run 2's first fight ("Hold R2: skip"), not a "New this run" card.

**Order after a fight:** the sim ends → on a loss, the **gate beat** → the **result** → (night end beats, §9a "Beat order").

**Gate beat (loss only):** all surviving raiders run straight down to the gate in the same 0.8 s (0.4 s at ×2; A skips), hit it once, a gate thud plays, "-6" pops at the gate and flies to the castle shield, which shakes once. It is shown after the sim ends and is not part of the replay. Reduced motion: only the "-6" pop at the gate.

**Fight result (moves on by itself):** a win shows 2 s, a loss 3.5 s, each at least the reading time of its text (§10). A moves on at once; Y opens the Tally; B or Start pauses it until A (R2 does nothing here). Setting: auto / longer (4 s / 6 s) / wait for A. Tips pause every auto timer.
- WIN or LOSS stamp (a loss shows no castle number again: the gate beat showed it), fight gold as one coin pop at the purse ("+◉7"), bond pennants over each unit (normal units: a linen "+1" banner; romance options: a rose "♥+1"), left to right 80 ms apart, one note higher each.
- **The why line.** On a loss: the castle line ("3 raiders reached the gate."), then one line with your partner's portrait, in her voice (text): her advice if one of its checks matches (§7, while advice is on), else the first match of rules 1-5. On a win: rule 6. Words are player words; rules 1, 2 and 4 name something you can change in prep. Run end's "Lost because" uses the rule line (not the castle line).
  1. An enemy-type rule killed a unit: "Their Ambushers jumped your archers."
  2. Your first unit fell in the first 3 s: "Isolde fell first. Your front line was too thin."
  3. One enemy did 40%+ of the damage: "Their boss did most of the damage."
  4. A trait was 1 short (the trait with the most units that is 1 short of its next step; a tie goes to the trait listed first in the column): "The Knight banner needed 1 more unit."
  5. Nothing matched: "Their team was stronger this fight."
  6. Win: "Zara did 38% of your damage."
- Why lines name units by their `short_name`.
- **Tap Y = Tally:** a linen sheet, one row per unit (max 10): damage dealt, damage taken, stars, bond gained. In prep, "Last fight" in the View panel opens the same sheet.
- Choice screens that follow (relic pick, perk pick) ignore A for the first 0.4 s, so mashing A through the result never picks for you.

**First-time tips** (13 shows on run 2; 14-15 when they first happen). One at a time, on the real screen: the thing it is about gets the focus frame, the rest dims 40% (still 3:1), one help-line sentence (max 80 characters), A closes it, and it goes to the Tips page. Tips wait in this order if two trigger at once, and they pause every auto timer. A tip ignores A for its first 0.4 s, so a buy press never closes it unread. Prices in tips are read from data (a Tactician run shows its own price).
1. First prep: "Buy units with gold. They walk onto the field."
2. First full field: "The field is full. More units wait on the bench."
3. The first time 2 of your units share a trait (points at that banner): "Same banner = stronger together. More on a banner = a bigger bonus."
4. The first time a combine is 1 copy away: "3 of the same unit become 1 stronger unit."
5. First Reroll in reach: "Reroll: pay ◉{reroll} for 5 new units in the shop."
6. First fight result with a bond gain: "Units who fight with you grow closer."
7. First romance option heart gain: "Win with her to fill her hearts. A heart opens her story."
8. First unit on the bench with a full bench: "Hold Y to sell a unit for gold."
9. First Midnight Bonus: "A gift for tonight. It is always good."
10. Last prep of night 1: "Night end: field units leave, bench units sell for gold."
11. First Start Night: "You carry up to ◉{war_chest} into the night. The rest waits at home."
12. First letter: "Pick a reply. Both are fine."
13. Run 2, first prep with Level Up: "Level Up: pay ◉{level_up} for 1 more unit on the field."
14. First Night Effect: "Tonight one banner gets +1. Use it."
15. First Damaged castle: "Your castle is hurt. Heal at the gate in the day."

Help-line prompts (not tips): run 1 night 2, first fight: "Tap R2: ×2 speed" once. Runs 1-3: tap Y on a field or bench unit shows "Hold Y to sell".

**Enemy types** add one rule each (no target rules):
- *Raiders:* fast, hit hard early: +20% attack speed, and +20% attack damage for the first 5 s (100 ticks) of a fight.
- *Engineers:* slow, armored: +20 armor, −10% attack speed.
- *Ambushers:* back-line jumpers. At the start of the fight, in id order, each jumps next to your lowest-id ranged unit (range 3+) that still has a free hex next to it, landing on the free hex next to that unit with the lowest hex index. They prefer ranged units as targets.
- *Shieldwall:* resists magic: takes 20% less damage from abilities.

Every enemy type has a melee body (Knight stat line) and a ranged body (Archer stat line, range 3), cost 1-5. Normal enemies only attack. Budget 60% melee / 40% ranged (Ambushers 40 / 60). Melee stand in the 2 enemy rows nearest you, ranged in the back 2, highest cost in the middle columns. **Elites have their type's rule ×2:** Raiders +40% attack speed and +40% attack damage for the first 5 s; Engineers +40 armor (−10% attack speed stays); Ambushers jump at the start and again at 8 s (tick 160) to your lowest-id ranged unit with a free hex next to it; Shieldwall takes 40% less damage from abilities. On run 1, night 1's elite has its type's normal rule (×1). Each enemy type has a 0.6 s entrance beat (code only), once per night before the first fight's prep; A skips; reduced motion: fade. Raiders run in from the tree line; Engineers march in step, shields locked; Ambushers drop from the trees; Shieldwall slams shields down with one thud. The night start card's flavor text is one line from Lord Malgrave for tonight's enemy type (text only).

**Unit limit:** units on the field = your level.

**The Company: the same 20 units every run.**
- **Your 20 units: the 18 starters plus Lirael Thornwood and Thalia Mossvale**, 6 / 5 / 4 / 3 / 2 by cost. Run 1 (the tutorial run) uses the 18 starters. Lirael and Thalia join from run 2, with a one-time card: "2 new recruits join your company."
- **All 20 are in the shop every night**, except your partner: she starts on your bench, so the shop sells the other 19. Her cost tier is one unit short, so its shop odds shrink by the same share (odds × units ÷ normal) and the rest is shared over the other cost tiers in line with their odds.
- No roster page, no units to unlock, no pool that grows. Unlock Points buy Castle Works, relics and perks instead (§6).
- **Why:** sims (B2, run 3, Normal, 600 runs each, ±4): the fixed 20 win **50.8%** of runs; all 28 written units open: 26.7%; a picked 20 out of 28: 23-27%. More units thin every trait. A fixed company keeps every run readable.
- **Hang Out unit** (non-partner): has **+2 copies in the shop tonight** (§5).
- **Data checks (CI):** the 20 hold 4+ units of every partner's Heart 3 trait; every trait in play has 2+ units costing 1-2; no two traits share more than 5 units; Royal Guard and Order of the Flame each have a 1-2 cost Knight.
- **Pass (D94):** B2, Normal, Castle Works off, 2,000 runs: **45-55%** run wins. A nightly CI job.

**Shop:** 5 units per roll. Reroll ◉2 (◉3 from difficulty Level 3, §6). Lock is free. New free shop before every fight.
- Selling gives back exactly what you paid. A combined unit sells for the gold paid for its bought copies (Refugee and free copies add 0). A Hired 2★ sells for 3 × its cost. Free units sell for 0.
- **When the night ends**, bench units sell for what you paid, field units leave for 0, free units give 0.
- Combine: 3 copies = 2★, 3 × 2★ = 3★, on the bench and the field. You can always buy the copy that finishes a combine, even with a full bench.
- If the field is full and the bench is full, you can only buy a unit that finishes a combine.
- **Auto-place:** a bought unit goes on the field if there is room: formation memory first (above), then its last hex this run if free, otherwise by `role`, first match wins: melee Knights in the front row (middle first); other melee Royal Guard in the front row; other melee in the second row (these two groups are for traits after 1.0); ranged (by `role`) in back-row hexes 1, 3, 5, 7, then the third row. It never pushes another unit off the field.
- **Trait count:** see "Who counts" below.
- **Last night's units:** the first shop of nights 2-4 shows 2 units from last night's final field (never your partner; only units with copies left and whose cost has shop odds above 0 at this prep's level). The shop stream rolls all 5 slots as normal; then the last-night stream replaces slots 4-5, so the shop stream and the odds of slots 1-3 never move. If fewer than 2 can show, the slots not replaced keep their normal roll. They wear a small linen "Back" tag. Test (paired, rule on vs off): D11 and D35 stay in band; if either leaves its band, the rule is turned off.

**Shop odds** (% for unit cost 1 / 2 / 3 / 4 / 5):

<!-- data-check: shop_odds -->
| Level | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| 3 | 75 | 25 | 0 | 0 | 0 |
| 4 | 55 | 30 | 15 | 0 | 0 |
| 5 | 40 | 35 | 20 | 5 | 0 |
| 6 | 25 | 35 | 30 | 10 | 0 |
| 7 | 18 | 27 | 35 | 18 | 2 |
| 8 | 10 | 18 | 30 | 30 | 12 |

What the odds mean: a 1-cost 3★ is a real one-night plan at level 3 (D13). A 3-cost 2★ needs level 4+. 4- and 5-costs are for late nights and Level Up. If D13 fails for only one partner cost, fix the short-tier odds rule first, not the copies.

In the game, the level block opens **"Shop chance"** (also View 2nd press, or R3): this level's odds row, the next level's row, and the copies left of each unit on your field.

**Level by fight** (before Level Up): start 3 → 3,3,4,4,5,5,6,6. Start 4 → 4 to 7. Start 5 → 5 to 8. Start 6 → 6,6,7,7,8,8,8,8. Start 7 → 7,7,8 and then 8.

**Level Up (priced, from run 2):** price **2 × current level** (3 → 4: ◉6 … 7 → 8: ◉14), Tactician half, rounded down. **Runs 2-3: max 1 a prep. From run 4: max 2 a prep.** Not at level 8. The free +1 level every 2 fights stays. Off on run 1. The pennant shows the new level and price ("Level 6 · ◉10"), with uses left as pips. Test (D11): forced fast-level bot vs forced reroll bot within 5 night points.

**Copies in the shop:** **11** / 15 / 12 / 10 / 9 per unit by cost, refilled every night. Sold units go back. 2-costs have the most copies because Hire, Refugees and the 2★ Midnight Bonus each take 3 of them. The chance for a unit = tier odds × (its copies left ÷ all copies left in that cost tier).

**Units:** cost 1–5. Each has 1 **origin** and 1–2 **classes** (romance options: 1 origin + 2 classes). Mana: +10 per attack, +5 when hit (max once per 0.5 s). Full mana = cast the ability. **Every ability is built from max 12 shared effects** (damage, heal, shield, stun, taunt, dash, buff, debuff, summon, burn, area, projectile). A test fails any unit that uses something else.

**Base 1★ stats:**

<!-- data-check: base_stats -->
| Cost | Health | Attack | Attack speed | Armor | Mana (start/max) |
|---|---|---|---|---|---|
| 1 | 550 | 67 | 0.65 | 25 | 0/60 |
| 2 | 650 | 82 | 0.70 | 30 | 0/70 |
| 3 | 800 | 97 | 0.75 | 35 | 20/80 |
| 4 | 950 | 120 | 0.80 | 40 | 30/100 |
| 5 | 1100 | 142 | 0.85 | 45 | 40/120 |

- Roles: Knight health ×1.25, attack ×0.8, armor +20. Archer and Mage health ×0.75, range 4.
- Stars: health ×1 / 1.8 / 3.24, attack ×1 / 1.5 / 2.25, abilities ×1 / 1.5 / 2.25.
- Armor: damage taken = `damage × 100 / (100 + armor)`, rounded down.
- Drill Yard (§6) adds to base health and damage before any % bonus.
- Rule of thumb: a 2★ unit of cost N ≈ a 1★ unit of cost N + 2.

**The 20 units** (names and bios in `writing/roster.csv`). ♥ = romance option.

| Cost | Units |
|---|---|
| 1 (6) | Wren Halloway, Gate Warden ♥ (RG Mage Archer); Hilde Brask, Gate Spearman (RG Knight); Tobin Reyes, Flame Squire (Flame Knight); Nell Cooper, Castle Archer (RG Archer); Ottilie Brand, Flame Acolyte (Flame Cleric); Lirael Thornwood, Elven Ranger (Elven Archer, from run 2) |
| 2 (5) | Elodie Marsh, Royal Physician ♥ (RG Mage Cleric); Kestrel Dunmore, Wildfire Scout ♥ (Flame Archer Mage); Magda Stone, Shieldbearer (Flame Knight); Dario Venn, Ember Archer (Flame Archer); Thalia Mossvale, Elven Druid (Elven Cleric, from run 2) |
| 3 (4) | Isolde Varn, Knight-Commander ♥ (RG Knight Cleric); Maren Ashby, Court Mage ♥ (Flame Mage Cleric); Greta Rook, Mercenary Captain ♥ (RG Archer Knight); Agnes Thorne, Battle Priest (RG Cleric) |
| 4 (3) | Seraphine Vale, Flame Spellblade ♥ (Flame Knight Mage); Sir Roland Ashford, Royal Champion (RG Knight); Zara Quill, Pyromancer (Flame Mage) |
| 5 (2) | Astrid of Eastmarch, Winter Duchess ♥ (RG Knight Mage); Celeste Morrow, High Priestess of the Flame (Flame Cleric) |

RG = Royal Guard, Flame = Order of the Flame. All 8 romance options are in the Company (#6–#8 play as normal units until M6b, §7). Every character is an adult (21+).

**Not in 1.0:** 8 more written units stay in the repo data, switched off: Sable Finch, Ithil Dawnreed, Sylvie Larkspur, Nyssa Silverbough, Vesna Kade, Kaelen Ashgrove, Odette Lark, Vivienne Crane. None is a romance option. They can come after launch only as a designed set that passes the D94 test on its own. They hold every Rogue unit, so **Rogue is not in play in 1.0**.

**Traits (8 in data, 7 in play):**

| Type | Trait | What it does | Steps | In the 20 |
|---|---|---|---|---|
| Class | Knight | Armor, front line | 2/4/6 | 8 |
| Class | Archer | Range, attack speed builds up | 2/4/6 | 6 |
| Class | Mage | Ability power, mana | 2/4/6 | 7 |
| Class | Cleric | Heals and shields | 2/3 | 7 |
| Origin | Royal Guard | More health; more with more Royal Guards | 2/4/6 | 9 |
| Origin | Order of the Flame | Burn damage | 3/5 | 9 |
| Origin | Elven | Dodge | 2 (4/6 after launch) | 2 (from run 2) |
| Class | Rogue | Jumps to the back line, crits | 2/4 | 0 (after launch) |

- Run 1 uses the 6 starter traits. Elven joins from run 2 (2 units, so only its first step).
- **Trait count:** each different unit on the field counts once for each of its traits (copies don't stack). Trait counts are checked once when the fight starts, with every bonus and the stacking rule included.

**One stacking rule (the buff limit).** From things that aren't units (Night Effect, Midnight Bonus, relic, partner perk), a trait gets **max +1 trait count per night**. Limited % bonuses on one stat add up to max +30%; the extra is cut.
- If two things give +1 to the same trait, the first one you got works. The other shows greyed: **"Already +1 tonight"**. A stat over +30% shows greyed "Max +30% tonight".
- Rested, buildings, Castle Works and difficulty are never limited. Crest is a relic, so it follows the +1 rule.
- **What is limited, by name:** Battle Standard (+10% health; +10% more on your highest-cost unit), Rank and File (+2% health per different 1-cost unit on the field, max +10%), War Drums (+15% main stat) and Armory (+10% attack damage tonight) are limited % bonuses and add up toward the +30% on their stat (Battle Standard + Rank and File = up to +20% health). Trait-count gifts (War Banner, Crest, the Heart 3 trait Midnight Bonus, Night Effects) follow the +1 rule. Mana Crystals (+10 start mana, flat), Old Bell (castle damage), Field Medic (first heal ×2) and Iron Wall (front row −10% damage taken) are not stat % bonuses, so they are never limited; Mana Crystals adds to Rested (+30 start mana in total).
- A test checks all combinations.

**Who counts** (one table, no other exceptions):

| | Unit | Copies | Partner | Building | Night Effect | Midnight Bonus | Relic | Partner perk | Rested |
|---|---|---|---|---|---|---|---|---|---|
| Trait count | yes, once per different unit | no | yes | no | yes (+1) | yes (+1) | yes, if it says so | yes, if it says so | no |
| Heart 3 challenge | yes, once per different unit on the field at fight start | no | she must be on the field; she is not one of the 3 others | no | no | no | no | no | no |
| Buff limit (+1 count / +30% stat) | never limited | — | never limited | never limited | limited | limited | limited | limited | never limited |
| Bond on a win | +1 (on the field at fight start) | no extra | +2 on runs 1-2, +1 from run 3 (§7) | — | — | — | — | — | — |
| Enemy budget | no | no | added: 3 (1★) / 9 (2★) | no | no | no | no | no | no |
| Castle damage | — | — | — | — | — | — | Old Bell: −1 per lost fight (min 1) | — | — |

The Relic column covers every relic; the Midnight Bonus column covers Armory, War Banner and the Heart 3 trait bonus. None of them adds to the Heart 3 challenge or the enemy budget.

**Night Effects.** Every dawn from day 2, the game rolls tonight's Night Effect **at random** and shows it on the dawn card **before** you spend gold, with tonight's enemy type and the big fight. Night 1 has none.
- **Every Night Effect is "+1 [trait] tonight".** No % buffs, no nerfs, never a ban.
- A Night Effect only rolls for a trait with **4+ units in your 20**, and never for your Crest trait. If none can roll, the night has none ("Tonight: no Night Effect").
- The same Night Effect never comes twice in a run.
- The help line shows the next bonus: "+1 Knight: 3 → 4 = next bonus!" (never "step" or "tier" on screen).
- If a 2-step trait (Cleric 2/3, Flame 3/5) tests **under** the D35 band, its Night Effect becomes "+1 and a free copy of the cheapest unit of that trait tonight" (card: "+1 Cleric tonight · a free Flame Acolyte").
- **A Quiet Word** is one of the random events (§5). Each partner has 5 worries in data (text), each tied to a different starter trait named in her data. On a night whose Night Effect buffs one of those traits, the event can roll and she tells that worry. Her Heart 4 scene resolves the worry you heard most with her (a tie or none heard: her first worry in data).
- Data checks: each trait is buffed by exactly 1 Night Effect; every partner has 5+ traits that can roll as Night Effects; each partner's 5 worries name 5 different starter traits.
- The buff shows as a ▲ icon on the trait column and on shop cards.

**Night Effects (8; 6 can roll in 1.0):**

| Night Effect | Buff |
|---|---|
| Iron Rain | +1 Knight |
| Hunter's Moon | +1 Archer |
| Storm | +1 Mage |
| Holy Night | +1 Cleric |
| The King Rides Out | +1 Royal Guard |
| Blood Moon | +1 Order of the Flame |
| Elven Moon | +1 Elven (needs 4+ Elven units; not in 1.0) |
| Fog | +1 Rogue (not in 1.0) |

**Enemy types (4),** rolled separately each night. An enemy type can't roll if it hard-counters tonight's buffed trait (its `counter_tags` list). **Run 1, night 1 is always Shieldwall.** All 4 are reskins of one shared enemy set.

| Enemy type | Style | Rule | Can't roll with buff on |
|---|---|---|---|
| Raiders | Fast, hit hard early | +20% attack speed; +20% attack damage for the first 5 s | Archer (they hit before Archer attack speed builds up) |
| Engineers | Slow, armored | +20 armor, −10% attack speed | — (Rogue after launch) |
| Ambushers | Back-line jumpers | Jump to your lowest-id ranged unit at fight start | Archer, Mage |
| Shieldwall | Resists magic | Takes 20% less damage from abilities | Mage, Order of the Flame |

Counter check: every buffed trait still leaves at least 2 enemy types that can roll (Archer: Engineers, Shieldwall; Mage: Raiders, Engineers; Order of the Flame: Raiders, Engineers, Ambushers; the others: all 4).

**Bosses get one signature rule each.** It shows on the boss card in prep, with a ghost marker on the units it will hit (Brannoc: your whole front row; Vex: your highest-cost unit, ties: lowest unit id; Malgrave: his lowest-health unit).
- **Brannoc the Ram** charges your front row at 10 s: every unit that started the fight in your front row takes 2 × his attack (armor counts) and is stunned for 1 s.
- **Vex the Night Hunter** jumps your highest-cost unit at tick 60 (3 s): he lands on the free hex next to it with the lowest index and attacks it.
- **Lord Malgrave** shields his lowest-health unit every 8 s: a shield of 15% of his max health for 4 s.
- At Level 4 (§6) the boss card shows both of Malgrave's rules and both ghost markers.
- `boss_power_pm` is tuned so bosses beaten stays 60-70% (D9). If D9 lands low, the first fallback is "a Brannoc loss costs +4 castle, a win heals +4".

**Midnight Bonus.** After fight `ceil(F / 2)`, the game rolls 1 of 10 bonuses **at random**. It shows as a card that says who gave it ("The steward found…"). Each is worth about 5–7 gold. Rules: always good, always does something for your field or shop right now (a bonus that would only show "Already +1 tonight" is not rolled), never repeats in a run, applies to the field you have. A free unit with a full bench goes to a temporary 10th slot; if it's still there when you Start Fight, you get one warning, then it leaves for 0 gold. The card shrinks to a corner icon after one A press. Bonus cards say "+1 [Knight] tonight", never "trait count".

The 10 Midnight Bonuses:
- +◉6
- +1 level now (only rolled at level 5 or lower)
- War Banner: the class with the most different units on your field at the start of the fight you just played gets +1 trait count tonight (ties: lowest trait id)
- A free 2★ copy of a random 2-cost unit (uses 3 copies; not rolled if no 2-cost unit has 3 left)
- 3 free rerolls
- Pick 1 of 3 shop units (cost 3 or less), free, 2 copies (uses 2 shop copies)
- Your highest-cost unit gets +25% health tonight
- Reinforcements: 2 copies of your highest-cost 1★ unit (cost 3 or less)
- Armory: your units deal +10% attack damage tonight (limited; not rolled if attack damage is already at Max +30% tonight)
- Your partner's Heart 3 trait gets +1 trait count tonight (only while she's on the field; the card says it doesn't count for the Heart 3 challenge)

**Relics.** At the end of nights 1–3, pick 1 of 3 relics (4 with the Collector starting perk). **On run 1: pick 1 of 2, from the 4 simplest relics** (marked *run 1*). A Bounty win adds a pick of 1 of 2 extra relics (Collector doesn't add a choice to it). A relic is a rule for the rest of the run. No dragging onto units. Each uses the shared effects. No relic gives gold every fight. Relics marked *buy* change what you buy, not just stats. **From run 2, each offer is built in this order:** (1) 1 *buy* relic that can show, if any; (2) the rest from open relics that can show and that you have not passed this run, at most 1 of relics 1-4 while 2 or more unheld relics 5-11 are open; (3) if still short, fill from relics 1-4, then from relics you passed this run (passed relics come back only here). A held relic never shows again this run. If fewer relics can show than the offer size, the offer shows all that can. If none can show, the pick gives +◉5 instead (card: "No new relic tonight · +◉5", pennant "A · Got it"). This also applies to the Collector and Bounty picks. The Bounty pick is built after the normal pick, and the normal pick's relics count as passed. Relics 5-11 are bought with Unlock Points (§6) before they can show up.

Built for 1.0 (11):
1. Battle Standard (*run 1*): your units get +10% health; your highest-cost unit gets +10% more.
2. Rank and File (*run 1*): each different 1-cost unit on your field gives all your units +2% health (max +10%).
3. Mana Crystals (*run 1*): your units start every fight with +10 mana.
4. Old Bell (*run 1*): a lost fight costs 1 less castle health (min 1).
5. Old Comrades: each night starts with a random 1★ 2-cost unit of the trait you had the most units of in last night's final fight (ties: lowest trait id; no 2-cost → a 1-cost; none → nothing). The dawn card says which trait.
6. War Drums: pick a trait; it gets +15% of its main stat (Knight armor, Archer attack speed, Mage ability power, Cleric healing, Royal Guard health, Flame burn, Elven dodge) for the rest of the run.
7. Hiring Sergeant (*buy*): Hire can pick a 3-cost unit (2★ for ◉11). Tested in the D40 band.
8. Fletchers' Guild (*buy*): Archers cost 1 less in the shop (min 1). Hire uses the normal cost. Like any unit, an Archer sells for what you paid.
9. Crest (*buy*): pick a trait with 4+ units in your 20. It gets +1 trait count every night for the rest of the run, and it no longer rolls as a Night Effect.
10. Field Medic: each Cleric's first heal per fight is doubled.
11. Iron Wall: your front row takes 10% less damage.

After launch: the 4 trait relics first (§11), then Haggler (*buy*: rerolls cost 1, but the shop shows 4 units), Royal Seal (*buy*: 4- and 5-cost units cost 1 less; they sell for what you paid) and Quartermaster (+◉2 per 3★, max +◉6 a night).

## 5. Day: the castle

**A day, step by step:**
1. Dawn: waiting heart scene and sealed letters in the dawn order (§7), Chapel healing, your partner says a dawn line (§7).
2. The **dawn card** (fixed rows, max 3) needs no press: it opens pinned top-right on the hub (§9a hub zones):
   1. "Tonight: +1 [trait] · [enemy type] · big fight: [wave]" (or "Tonight: no Night Effect"); every night: "Elite: their rule ×2" ("Elite: their rule" on run 1 night 1; the big fight on nights 1 and 3, and fight `ceil(F / 2) + 1` from night 2).
   2. Her ask (from run 3, §7).
   3. "Last night: lost [castle icon] 6 · [state]" or "Last night: the walls held" (always shown). A waiting heart adds its "New in the Gallery" stamp here.
   Runs 2+ show the dawn card on day 1 (rows 1-2). Run 1 night 1 has no dawn card: row 1 shows on the first prep's help line, and from run 3 the night-1 ask shows there and under her trait banner. The first time you see a new system, a one-line tip explains it (A to close). Max 1 tip per screen open; all tips are on the Tips page in the pause menu.
3. A random event, if one happens (from run 3; every day 2-4 from run 5).
4. **Day shop:** buy what you want with your gold. There is no action limit. Some things can only be bought once or twice per day (table below). You can undo any buy until you press **Start Night**: press B on a bought row (it undoes the last buy on that row first). Undo gives back what that buy cost. If one buy of the same kind is left that day, it drops to the 1st price and the difference comes back. A Hang Out that filled a step or heart can't be undone (its row shows no undo). The screen shows your gold and what each buy does tonight.
5. **Start Night** shows the War Chest line (§3): "Carry ◉25 → tonight +◉8 pay · ◉12 stays home" (day 4: "Carry ◉37 → tonight +◉8 pay"). The night starts.

On run 1 there is no day 1: the run starts at night 1 prep, right after the partner pick. The day shop opens on day 2.

**Day → night line:** the Start Night card and the first prep's help line list your day buys as their night effect ("Start level 5 → 6", "Elodie Rested: +20 mana", "Kes: +2 in the shop", "2★ Ember Archer on the bench"). The first prep's help line shows this line first, then the next-bonus hint after the first buy.

**Day shop: 2 tabs.**
- **Castle tab:** the painted yard: castle health, buildings, Heal Castle. The hub watchtower shows tonight's waves for free.
- **Units tab:** rows in this order: your partner, units you can Hire (tonight's buffed trait first), then the units closest to their next step. Each row shows the bond bar and two pennants: "Hire 2★ · ◉5" (1-2 cost units; 3-5 cost show "—"; a 3-cost shows its price with Hiring Sergeant) and "Hang Out · ◉3". A buys the focused pennant, B undoes. D-pad up/down moves between rows; left/right moves between the row's Hire and Hang Out pennants. The right stick jumps 5 rows. No hold-to-keep-buying.
- Every row has a **"Tonight:"** line, max 60 characters (for example "Tonight: +3 more night pay" or "Fights beside you tonight: +2 in the shop").

<!-- data-check: day_shop -->
| Buy | Gold | Limit per day |
|---|---|---|
| Building upgrade | see building table | 1 level per building |
| Hire (a 2★ unit on tonight's bench, cost 1–2; from run 2) | **3 × cost + 2** (◉5 / ◉8) | 1 |
| Heal Castle (+6 castle health) | **◉5**; the 2nd in a day **◉8** (Level 2+: ◉7, 2nd ◉10, §6). While Breached, the first Heal that day is ◉3 for +8 at every difficulty level. | 2 |
| Hang Out with any unit in your Company (the 18 starters on run 1) | **◉3; the 2nd in a day ◉5** | 2 (not the same unit twice) |
| Event options | as listed | — |

Free: reading events, the Gallery.

**Buildings:**

<!-- data-check: buildings -->
| Building | Level 1 | Level 1 effect | Level 2 | Level 2 effect |
|---|---|---|---|---|
| Treasury | **◉8** *(sweep 7 / 8)* | Night pay 8 → 11 | **◉9** *(sweep 8 / 9)* | → 14 |
| Barracks | **◉18** | Start level +1 | **◉28** *(sweep 24 / 28)* | Start level +1 more (+2 in total) |
| Chapel | ◉10 | +5 castle health every dawn, never above max | — | — (1 level only) |

All building levels together cost **◉73**. Treasury L2 must earn back at least its price when bought on day 2: at its ◉9 price, bought on day 2 it pays back 3 × ◉3 = ◉9 (more than its price at ◉8). Buy early or skip: Treasury and Chapel pay back best on days 1–2. **Day 4:** Chapel is greyed ("No dawn left"); Treasury shows "Pays only tonight: +◉3". If D3 fails on every sweep cell (day-4 cap off and on), the War Chest drops to ◉15, then Hire to 3 × cost + 1.

**Limits:** every start-level cap is 7. The castle gives you a head start but never solves the night before fight 1. An event option that would do nothing because of a limit is not offered.

**Day shop details:**
- **Hire (from run 2):** pick a 1-2-cost unit from your 20 (sorted by tonight's buffed trait, then your partner's traits). It starts tonight on your bench **at 2★**, uses 3 shop copies, counts for combining, and **sells for 3 × its cost** like any 2★ (so the only loss is the +2). Max 1 a day. With Hiring Sergeant, Hire can also pick a 3-cost unit (◉11).
  - Tests: D40 (one Hire adds +4 to +8 night points); a Hire plan within 5 run points of the median plan; a "hire and sell" bot (Hire, sell in fight 1 to carry gold past the War Chest) never beats B2.
- **Heal Castle:** +6 castle health, never above max. While Breached, the first Heal that day is ◉3 for +8 at every difficulty level (§3). At full castle the gate pennant greys: "Castle is full".
- **Hang Out:** +6 bond with any unit in your Company, and a short line (§7).
  - **With your partner:** she is **Rested** tonight (+20 mana at the start of every fight). Partner Hang Out is greyed out when it would do nothing (bond full this run and already Rested). While Breached she is Rested for free (§3).
  - **With anyone else:** that unit has **+2 copies in the shop tonight**. Her shop cards wear the house ribbon with a rose edge (a ♥ pip in High contrast). On a full bar (full for this run or Bar full) the bond part is greyed out, but the +2 copies still count, and the card says "No bond today" (before M6b, #6-#8 never show Bar full until 100; Full for this run still applies at 40, and the bond part greys like any unit). Test: one non-partner Hang Out adds +2 to +5 night points (paired); raise to +3 copies only if it tests under 2.
  - See §7.

**Random events (from run 3):** runs 3-4: days 2-4, 50% chance at dawn. From run 5: one event every day 2-4. 5 events, none twice in a run. Reading is free. Event cards wait for A.
1. **Travelling Merchant:** pay ◉6 for +1 start level tonight (still max 7), or say no. In the D3 sweep.
2. **Refugees:** pay ◉2 for a random 2-cost unit on your bench. It uses a shop copy and sells for 0. Or send them away. (Gameplay only.)
3. **Traitor in the Walls:** pay ◉6, or ignore it and risk it: 50% chance of no free shop before tonight's big fight. Political/military only.
4. **Envoy:** pay ◉8 to reroll tonight's Night Effect once. Only offered if another Night Effect is possible. The enemy type rerolls too if needed. (Envoy comes before the day shop.)
5. **A Quiet Word** (partner): she tells you one of her 5 worries, the one tied to tonight's buffed trait (§4). Text only. Not offered on a night with no Night Effect, or if she has no worry for that trait. Pick 1 of 2 replies. Both give +5 bond, plus +◉2 after fight 1 or 1 free reroll tonight. Free.

**D3 test (day plans):** B2 plays these day plans: **"spend nothing"**, **"smart day"** (Treasury on its first day only, Chapel on days 1-2 only, Heal when Damaged or Breached, Barracks when gold ≥ price + 10, partner Hang Out if gold is left; never buys a greyed row), **"Hire every day"** (1 a day) and **"romance day"** (both Hang Outs every day, partner first; on the run-3 profile with asks on). Pass at Normal and Level 3, with Castle Works off and on full meta: **smart day beats spend nothing by +4 to +10 run points; no fixed plan beats smart day; spend nothing at or below the median; romance day within −5 to 0 of the median.** If romance day costs more than 5, the 2nd Hang Out drops to ◉4. If D3 fails on every sweep cell (day-4 cap off and on), the War Chest drops to ◉15, then Hire to 3 × cost + 1.

**D33 (gold piles):** median coffers at Start Night ≤ ◉10; median gold lost at run end (unspent when the last fight starts) ≤ ◉5; per night, the top 10% of gold spent is ≤ 1.5 × that night's median, also with Bounty always on. Run with Castle Works off and on full meta, with the day-4 cap as chosen by the §8c step 5 sweep.

## 6. Progress between runs

**Unlock Points:** `max(floor, (1 per fight won + 3 per night survived + 5 per boss beaten + 15 for winning the run) × difficulty bonus)`, rounded down.
- `floor` = 15 in your first 3 runs. Otherwise 0.
- The floor is a welcome gift: a fast loss on runs 1-3 still gets it. Only Give up run skips it.
- Gold left at the end of a run gives no points.
- Difficulty bonus = 1 + 0.1 × difficulty level. Assist runs get ×1.0.
- Losing on night 2 ≈ 15 points in your first 3 runs (the floor), 10–14 from run 4. A full win ≈ 55–65. **Quit to Menu** keeps the run. **Give up run** (pause menu, asks once) ends it as a loss with no floor.
- When everything is bought, every 100 more points add a charge to your lord's banner on the Roll of Arms (cosmetic only).
- Hearts, scenes, partner paths and romance options never cost Unlock Points.

**What Unlock Points buy.** One page, row 1 of the Roll of Arms. Everything here makes runs easier over time and lets you take on higher levels. Units are never bought: your 20 stay the same (§4).

**Castle Works:**

<!-- data-check: castle_works -->
| Upgrade | Rank 1 | Rank 2 | What it does |
|---|---|---|---|
| Walls | 40 | 80 | +5 max castle health per rank |
| Reserve | 20 | — | +◉5 start gold |
| Tithe | 30 | 50 | +◉1 night pay per rank |
| Drill Yard | 90 | 130 | +3% health and damage for all your units per rank (base stat, before the +30% buff limit) |

**Relics:** relics 5-11 (Old Comrades, War Drums, Hiring Sergeant, Fletchers' Guild, Crest, Field Medic, Iron Wall) cost 15 each before they show up in relic offers. Relics 1-4 are open from the start.

**Starting perks (from run 4; pick 1 per run).** Each is worth about ◉9-15. Full Coffers and Fortified are free from the start; the next 4 cost 25 each.
- Full Coffers: +◉15 at the start
- Fortified: +10 max castle health (on top of Walls and Assist)
- Veteran: +1 start level on nights 1 and 2
- Tactician: Level Up costs half (hidden until Level Up is on)
- Master Builder: your run's first 2 building levels cost half (rounded down)
- Collector: relic picks show 4 choices (not the Bounty relic pick)
- Sworn Shield (per romance option, earned at heart 5, never bought): as partner she is 2★ one night before her `partner_2star_night` (night 1 if that is 2)

**Total:** Castle Works 440 + relics 105 + perks 100 = **645 points**, filled around run 15 *(sweep ±20%)*. **The cheapest buy, a relic at 15, is always in reach: even a lost run 1 buys one.**

**Tests for what points buy:**
- **Price-by-power** covers Castle Works only: every rank gives at least 0.4 run points per 10 Unlock Points (Normal, B2, 2,000 runs). Relics are tested by D16, perks by D51.
- Drill Yard is simmed as a real unit stat. If one rank gives more than +8 run points, it drops to +2% per rank.
- Sims so far (B2, run 3, Normal, 600 runs, ±4): no upgrades 50.8%; castle 50 alone 60.2%; +◉5 start gold 56.5%; +◉2 night pay 57.0%; enemies −5% (stand-in for Drill Yard) 64.7%; **all four 75.8%** (+25).
- The **"full meta" sim profile** = all Castle Works + best perk + relics 5-11. Every difficulty target is tuned on it.

**Show each upgrade where it acts:** the castle bar reads "50 (Walls +10)"; the purse and the Start Night line show Reserve and Tithe; unit cards show Drill Yard. Each upgrade adds a prop to the hub (stone ring, strongbox, tax cart, practice yard; rank 2 adds a piece, no repaint). Hub line: "Your castle grows. Your company stays the same." The run-end screen names the next buy: "Next: Walls 2, 80 points". From game step G4 (§11), your partner may say one text line when you buy a rank.

**Run-start toggle: "Castle Works: All / Off".** A win with upgrades off counts at its level and gets a "Bare" mark. Per-rank toggles come in G4 (§11).

**Assist (instead of an easy mode).** On the run-start page, one "Assist" row (default off) opens:
- **Story** preset (one press: castle +40, enemy 70%, retry once) and **Story+** preset (one press: castle +40, enemy 55%, retry every night), or set each:
- castle health +0 / +20 / +40 (on top of Walls);
- enemy strength 100 / 85 / 70 / 55% (one more multiply in the budget order, after difficulty);
- retry a lost night: off / once per run / every night. **Retry:** only when the castle falls; the night restarts from its dawn save (gold, coffers, castle, bonds, Night Effect and waves as at that dawn).
- Change Assist at any dawn from the pause menu. Stored in `RunState` and the input log (never in Settings), so replays stay exact.
- Unlock Points ×1.0; hearts, scenes and partner paths count in full. An assisted run shows an "Assisted" badge, is not a "Best win" and does not open difficulty levels. Assist can't mix with levels 1-5.
- Tests: B2 with Story wins ≥ 75% on the run-1 profile; B1 with Story+ wins ≥ 95% on run 1; enemy 85% alone: 55-65%; Story with full meta stays under 97%.
- Until your first win (an Assisted win counts), a lost run on runs 1-3 ends with one offer: "Next run with Story help?" A turns Story on for the next run; B or "Not now" closes it. Focus starts on the One more run seal, never on this pennant (it is one press up).

**Difficulty levels 1-5 (levels 6–10 after launch).** Each level adds one harder rule on top of the last. Hearts, scenes and romance options are never locked behind difficulty.
- Level 1: enemy budget ×1.1, ×1.15 on nights 2-3 *(sweep 1.15 / 1.2; swept again if the night base moves, D106)*.
- Level 2: max castle health −15 (from your max, so Walls still count), and Heal Castle costs ◉7 (2nd in a day ◉10).
- Level 3: Reroll costs ◉3 *(sweep 3 / 4)*.
- Level 4: enemy budget ×1.12, multiplied with Level 1's multiplier (×1.23; ×1.29 on nights 2-3), and Lord Malgrave also uses the signature rule of the night-2 boss you did not meet this run.
- Level 5: no retry on the final boss, and enemy health +5%.
- **Band (D44):** on the full-meta profile (Normal ≈ 75-85%), each level costs **8-12 run points** from the one below (2,000 runs, median partner), and **Level 5 lands at 20-30%**. Both bands must pass. A level that misses the band gets its number moved, not a new rule.

**Per-partner climb.** Your first Normal win opens Level 1 with that partner. Beating Level N with a partner opens Level N+1 for her. With a partner you have never climbed with, you may start at any level up to 2 below your best level with anyone. 8 partners × 5 levels = 40 "Best win" marks, shown as charges on her banner in the Gallery and on the partner pick. This is the long goal once Castle Works is full. The partner pick shows her highest Best win and the next level's rule in one line ("Best: Level 2 · Next: Reroll ◉3"). Each Best win also adds a 2 px linen notch to the bottom edge of her wall pennant on the field (max 5); the full streamers show on her Gallery banner, the partner pick, and the title once her banner hangs there.

**Run 1 is the tutorial run.** With no save, "New run" is the tutorial: the partner pick shows Isolde Varn as the suggested partner, and the tutorial night is run 1 night 1 (fixed seed with one locked replay test per shipped romance option, always Shieldwall enemies, the run 1 tips from §4). The run goes on to day 2's dawn (run 1 has no day 1) and plays out as a normal run with the 18 starters. "Tutorial" stays as a replay row. The tutorial does not teach Level Up.

**New this run (max 2 new things per run).** New systems turn on over the first 4 runs. Each run starts with a **"New this run"** card (max 12 words per thing, with its button icon).

| Run | New this run | Notes |
|---|---|---|
| 1 | (start) | 18 starter units, 6 traits, partner, bond bars, hearts. Relics: pick 1 of 2 from the 4 simplest. No day 1: start at night 1 prep. Day shop from day 2 with buildings, Heal Castle and Hang Out. No Hire, Level Up, events or asks. No starting perks. Prep timer hidden. |
| 2 | Hire (2★) + Level Up (priced, max 1 a prep) | Lirael Thornwood and Thalia Mossvale join (units, not systems). ×2 fight speed becomes the default. "Hold R2: skip" is a help-line prompt. The card lists only Hire and Level Up; the recruits get their own card. |
| 3 | Events + her asks | The card also says: "From now she earns hearts by her asks: +1 bond per win, +5 per ask." |
| 4 | Bounty + starting perks | Bounty is off by default. Level Up goes to max 2 a prep (shown by the pennant pips). |

- All turn-ons live in one `RunFeatures` resource by run number. CI runs 100 B1 runs for each run 1–4 setup as a crash check. The balance grid always uses "all on".
- A **"Veteran start"** option on the first menu turns everything on; its first run has a day 1 like every later run.

**Run-end screen (max 5 rows):** result, Unlock Points bar (with the next buy; "Can buy: <name>" when one is in reach), the partner's next heart, top bond gains ("Full for this run" if a bar hit 40), one run badge. Gold in/out and the rest (highest level beaten with this partner, relics picked, the Heart 3 backup counter, the full gold log) is behind "More". Hearts that have no next dawn play here, in the dawn order (§7). Its look is in §9a. Run badges include "Held Strong": won the run with the castle Strong (75%+) at every dawn.
- **Where the castle fell:** a lost run's "More" shows the 3 fights that cost the most castle health (night, fight, health lost, that fight's why line).

**Rule:** you can always win a run with no upgrades (Castle Works off ≈ 45-55% on Normal, D94). No forced grind.

## 7. Adult layer: bonds and romance

**The idea:** every unit in the game has a **bond bar**. You fill it by using that unit in fights. A full step (normal units) or heart (romance options) on the bar unlocks something. **8 of your 20 units are romance options** with hearts and scenes. The other 12 give smaller rewards. Romance options #6–#8 are built as normal units first (§11): they get steps at 10 and 20 (2 chats), then **keep saving bond up to 100** (max 40 a run). Their bar shows "x/100 · Story coming soon" until they become romance options. More romance options can come after launch.

**Who you are.** You are the castle's lord. You have no name and no fixed face, so any player can step in. Units call you "my lord". You are an adult who leads the defense. Every bond grows from fighting side by side and spending time together, never from rescue, debt or ownership. You came from far away (the working title's "summoned to another world") and took the job. Nobody makes a big deal of it. (No princess character: the title is a working title.)

**Bond points**
- Saved on your profile, kept between runs, never lost (a lost run keeps them too).
- **Win a fight with the unit on the field at fight start: +1 bond.** Copies don't stack (3 copies or a 3★ still give +1). Big fights give the same +1.
- **Your partner:** +2 per won fight on runs 1-2. **From run 3: +1 per won fight, and her hearts come mostly from her asks** (below).
- **Hang Out** (day shop): +6 bond with one unit.
- **Her ask** done: +5 bond with your partner. **A Quiet Word** (event): +5 bond with your partner.
- **Max 40 bond per unit per run, from all sources.** When a unit reaches it, its bar shows **"Full for this run"** (in the day shop and at run end). A bar that is completely full (20/20 or 100/100) shows **"Bar full"** (#6–#8 before M6b: only at 100). Hang Out on a full unit still gives Rested (partner) or the +2 shop copies, and the card says "No bond today" (partner Hang Out is greyed out if she is also already Rested).
- A winning run from run 3 (about 22-25 wins) reaches about 40 partner bond with 3 asks (+15), or 2 asks + 1 partner Hang Out (+6). **Fallback:** if D22's 85% line fails, an ask gives +6 (not more bond per win).
- The fight result shows bond over each unit that earned it: a linen **"+1" banner** for normal units (also #6–#8 before M6b), a rose **"♥+1"** only for romance options. The side panel shows the unit's bar.

**Two kinds of bar**

| | Normal unit (12 units, + #6–#8 until M6b) | Romance option (8 units) |
|---|---|---|
| Bar size | **20 points, 2 steps of 10** | 100 points, 5 hearts of 20 |
| Step 1 / Heart 1 | Chat 1 (sealed letter) + a close-up crop from the unit's bible | Heart 1: chat + scene |
| Step 2 / Heart 2 | Chat 2 + **veteran colors** + its charge as a pennant on the living wall while it is on your field (§4) | Heart 2: chat + scene + partner perk 1 |
| Heart 3 | — | Heart 3: chat + scene (needs the Heart 3 challenge, below) |
| Heart 4 | — | Heart 4: chat + scene + partner perk 2 |
| Heart 5 | — | Heart 5: chat + scene + Sworn Shield starting perk |
| Time to fill | about 2 runs if you play the unit often (about 12 bond a run) | about 2 hearts per partner run (cap 40), about 3 partner runs; 5–8 runs if not |

**Veteran colors:** a code palette swap from 2 presets per unit, picked by the art pass from its house palette and checked by `check_palette.py`. No new paintings.

**Every stage has a chat.** A normal unit's chat is about **40 words**: pick 1 of 2 replies (both are fine, no wrong answer). The 2 chats of a normal unit tell one small story. Normal units' chats are friendly or a bit flirty, always SFW. No scenes. A romance option's chat (about 60 words, pick 1 of 2 replies) comes right before her heart scene and leads into it. Heart scenes: Hearts 1-2 about **250 words**, Hearts 3-5 about **450**. Step chats show as sealed letters (§9a).

**Chat shape:** the unit's text (with an optional stage note), 2 player replies (max 12 words each, both fine) and the unit's short answer to each (max 20 words).

**Your partner**
- At the start of a run, pick 1 romance option as your **partner** (switching between runs is free). The partner pick shows only romance options that are built (5 from M6; all 8 after M6b). Romance options are never locked behind Unlock Points.
- **Partner pick screen:** portrait, traits, role words ("front line", "healer"), a 12-word pitch line, "Next: Heart X — what is needed", the hook line and her "Best win" charges (§6). On run 1 Isolde Varn is marked as suggested.
- Your partner is the **only unit that stays between nights**. She starts each night on the bench. She can't be bought, sold or combined, takes a field slot when placed, and auto-places on her last hex.
- **Partner stats: always 3-cost stats** (whatever her shop cost is). **1★ before her `partner_2star_night`, 2★ from it** (default night 3, so 1★ on nights 1–2; one night earlier with Sworn Shield).
- While she is your partner she is not in the shop (the shop sells the other 19, §4).
- Your partner gets her ask, the dawn line, A Quiet Word, her advice and the Midnight Bonus for her Heart 3 trait.
- The other romance options are normal shop units that run. You can still fill their bars by playing them, just slower.

**Her ask (from run 3).** Each night your partner asks one thing (dawn card row 2; night 1: the first prep's help line), shown under her trait banner in prep ("♥ Isolde asks: win with me in the front row · 0 / 1").
- Done = **+5 bond** (inside the 40 cap), a ♥ on the fight result and her short text line. Not done = nothing lost. One fight completes at most one ask. An ask done at full bond still shows the ♥, her line and "Full for this run".
- Max 4 asks a run, never the same twice. An ask only rolls if tonight's shop makes it possible. Every ask is checked from the fight log.
- **5 shared templates, filled from her data:** (1) win a fight with her in her row (her `ask_row` field: front or back); (2) win a fight with her and 2 other units of her Heart 3 trait; (3) win a fight with her still standing; (4) win tonight's big fight with her still standing; (5) lose no fight before Midnight.
- **1 signature ask per partner** (her data, built from shared checks, e.g. Isolde: "win a fight where none of your back-row units takes damage", from the fight log's damage events): rolls at most once a run, on night 3 or 4, counts toward the max 4, and has the same 30-80% done-rate band.
- **D22:** B2-bond doing asks vs ignoring them ≤ 5 run points apart; each template's done rate 30-80%; winning runs with 3+ asks done hit 40 bond in ≥ 85%; runs with no asks and no Hang Out hit 40 in ≤ 15%; B2-bond doing asks, losing on night 2, still reaches Heart 1 in ≥ 90%. Breach days are included in the D22 sims.

**Her cut-in (presentation only):** her first cast each fight shows a 0.5 s face cut-in (0.3 s at ×2), a crop of her talk puppet. Until game step G4 (§11) it is always the fierce face; G4 adds worried (while Breached) and smile (3+ of her Heart 3 trait next to her). On the fight that completes her ask or her Heart 3 task: "♥ She saw that." on the result and one heart-reached bark. Max 1 a fight; off with Reduced motion.

**Her advice (on for runs 1-5, then off by default; a setting):** after a lost fight, one **text** line in her voice, from 9 fixed checks (first match wins): no Knight or Royal Guard in the front row; your back line died first; ◉30+ and level below (fight number ÷ 2) + 3 → "Level up" (only while Level Up is on); a trait 1 unit from its next bonus; 2 copies of a unit (a 3rd makes 2★); ◉30+ unspent at fight 4+; bench holds a unit that would add a trait bonus; tonight's buffed trait has 0 units on the field; enemy type tip. Max 1 line per lost fight. It shows as the loss's why line (§4): one line, one timer.

**Partner fairness levers** (per romance option in data, each changes only her as partner): lever 1 `partner_health_pm` (default 1000, steps of 50, 800-1400); if she still misses the gate at a lever end, lever 2 `partner_attack_pm` (default 1000, 900-1150); only if lever 2 also ends, lever 3 `partner_2star_night` (default 3; 2-4). Tuned with paired 2,000-run forced-partner sims. Abilities stay as written. The partner gate passes before M6 writing locks.
- **D23:** every shipped partner within ±5 run points of the median partner on the run-3 profile, and ±8 on the run-1 and full-meta profiles. A fail counts only if it repeats on fresh seeds.
- **Partner gate:** with Castle Works off on Normal, every partner wins 40-62% of runs (first sims on the fixed 20: Winter Duchess 86%, Wildfire Scout 28%); on Level 5 with full meta, every partner wins 10-35%.

**Hearts, scenes and partner perks**
- Hearts unlock in order. Heart 1: 20 points. Heart 2: 40. Heart 4: 80.
- Points keep saving past a locked heart (up to 100). The hearts then unlock in order.
- A heart filled in the day (Hang Out, event) plays its chat **and** scene together at the next dawn. Hearts filled on day 4 count as "no next dawn" (run-end screen). A normal unit's step chat plays right away.
- **#6–#8 before M6b:** as normal units they get steps at 10 and 20 (2 chats), then keep saving bond up to 100 (max 40 a run). The bar shows "x/100 · Story coming soon". The fight result shows the "+1" banner, not ♥. They never show "Bar full" until 100; "Full for this run" still applies at 40, and the bond part greys like any unit. When they become romance options, their hearts unlock in order, max 1 scene per dawn, in the dawn order; anything not played waits for the next dawn (and shows in the Gallery with "new"). Their step chats stay.
- **Heart 3:** 60 points **and the Heart 3 challenge: win any fight with her on the field and 3 other different units with her Heart 3 trait** (counted at fight start; units only; copies and bonuses don't count). It counts any time after Heart 2, as partner or as a shop unit, and it saves. So if you already did it, Heart 3 opens as soon as she reaches 60 points. The trait column shows "♥ Isolde: 2 / 3 Knights". **Backup:** after the run where she reaches 60 points, 1 more run with her as partner that wins 4+ fights with her on the field skips the challenge ("she tells you anyway"). The Gallery and run-end screen show the backup counter.
- **Heart 5:** 100 points, plus one won run with her as partner after Heart 4. Unlocks the Sworn Shield starting perk for her.
- **Partner perks:** each romance option has 2 (from hearts 2 and 4). They are side-grades built from the shared effects. At dawn on day 3 you pick 1 unlocked perk of your partner for the rest of the run. 0 unlocked: no pick. 1: it applies on its own ("A · Got it"). 2: pick 1.
- Example (Knight-Commander): *Front Oath* (+25% health in the front row), *Last Stand* (under 30% health: 40% less damage taken for 3 s, once per fight).

**The 8 romance options**

All are adults with a stated age of 21 or older, with adult bodies and faces. All 8 are in the 18 starter units, so run 1 already shows them all (#6–#8 as normal units until M6b). Personalities: no two are the same type. The first 3 personalities are working notes, to confirm with the art test (§11).

| # | Romance option | Name | Age | Personality | Shop cost | Origin | Classes | Heart 3 trait | Role words | Pitch (12 words) | Build |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | Knight-Commander | Isolde Varn | 31 | Stern, dutiful leader | 3 | Royal Guard | Knight, Cleric | Knight | front line, tank | "She holds the front line, and expects you to hold it too." | M3 (art test) |
| 2 | Court Mage | Maren Ashby | 27 | Sharp-tongued bookworm | 3 | Order of the Flame | Mage, Cleric | Mage | back line, damage | "Fire spells, old books, and a sharp tongue she softens for you." | M6 |
| 3 | Mercenary Captain | Greta Rook | 33 | Gruff, money-minded veteran who hides a soft heart | 3 | Royal Guard | Archer, Knight | Archer | back line, damage | "She fights for gold, but stays for you. Don't tell her crew." | M6 |
| 4 | Royal Physician | Elodie Marsh | 31 | Calm carer, bossy about your health | 2 | Royal Guard | Mage, Cleric | Cleric | healer, back line | "She patches up your soldiers, then scolds you for skipping your sleep." | M6 |
| 5 | Flame Spellblade | Seraphine "Sera" Vale | 27 | Cocky show-off duelist who hates to lose | 4 | Order of the Flame | Knight, Mage | Order of the Flame | front line, burst damage | "Best blade in the Order, and she will tell you so. Often." | M6 |
| 6 | Gate Warden | Wren Halloway | 29 | Shy, quiet and loyal; speaks up only when it counts | 1 | Royal Guard | Mage, Archer | Royal Guard | back line, damage | "Ten years on your walls, and she finally has something to say." | M6 as normal unit, M6b romance |
| 7 | Wildfire Scout | Kestrel "Kes" Dunmore | 24 | Teasing free spirit who hates walls and loves the woods | 2 | Order of the Flame | Archer, Mage | Archer | back line, fast damage | "She shoots flaming arrows and laughs at danger. Try to keep up." | M6 as normal unit, M6b romance |
| 8 | Winter Duchess | Astrid of Eastmarch | 34 | Cool, proud noble who slowly lets her guard down | 5 | Royal Guard | Knight, Mage | Mage | front line, control | "A proud duchess who froze the east road. Melting her takes time." | M6 as normal unit, M6b romance |

Short backgrounds (all SFW, no flagged themes): the Royal Physician runs the castle's sick hall; the Flame Spellblade is the Order's champion, sent to hold the north tower; the Gate Warden has guarded the gate for ten years; the Wildfire Scout leads the woods patrols; the Winter Duchess rode in with her own banner to hold the east wall. All chose to be here.

Each romance option has a house color and a coat of arms that puns on her name (§9a).

**Heart 3 trait rules.**
- First batch of 5 (M6: #1–#5): no trait is the Heart 3 trait of more than 1: Knight, Mage, Archer, Cleric, Order of the Flame.
- All 8: every starter trait is the Heart 3 trait of at least 1, and no trait of more than 2: Knight 1, Mage 2, Archer 2, Cleric 1, Order of the Flame 1, Royal Guard 1.
- The 20 hold 4+ units of every Heart 3 trait (CI data check, §4). All 6 starter traits can roll as Night Effects, so every partner has 6 possible Night Effects (5 with a Crest).

**Hang Out (day shop)**
- Pick any unit in your Company. **+6 bond** with that unit. Max 2 Hang Outs per day, not the same unit twice in a day. Cost: **◉3, the 2nd one that day ◉5.**
- **With your partner:** she is **Rested** tonight: she starts every fight with +20 mana. She says a Hang Out line from her set. Greyed out when it would do nothing (bond full this run and already Rested).
- **With anyone else:** that unit has **+2 copies in the shop tonight** (§5). A normal unit says a line from a shared pool for its first class (text only).
- A normal unit's step chat earned by a Hang Out plays right away in the hub. It doesn't count toward the dawn max. A heart filled by a Hang Out plays its chat and scene together at the next dawn. The Hang Out result says "♥2 reached! Plays at dawn." (on day 4: "Plays at the end of the run." if it is first in the dawn order, else "Added to her Gallery.")
- A Hang Out that fills a step or heart can't be undone (its row shows no undo).
- The Units tab shows each unit's bar, so you can see who is close to the next step.

**Lines**
- **Partner short lines come in 3 sets by heart level** (hearts 0–1, 2–3, 4–5). Per set: 3 dawn lines, 2 end-of-night lines, 6 Hang Out lines. A line doesn't repeat until every line of that kind in her set has played. Plus 1 "we lost a fight" line (`fight_lost`) shared by all sets (the first lost fight each night).
- **Her dawn line reacts to last night:** 4 condition lines per partner (neutral in tone, so they fit every heart level), used instead of a normal dawn line when true, in this order: Breached; you did her ask; last night cost 10+ castle health; last night had 0 lost fights.
- **Normal-unit Hang Out lines:** one shared pool by class (5 classes × 2 lines), text only. The unit's first class picks the pool.
- Partner short lines are max 12 words each.
- Run-end lines are neutral in tone, so they fit every heart level.
- Your reply in her Heart 2 chat is saved and recalled in her Heart 5 scene. Her Heart 4 chat has one sentence in 2 versions: one names the ask you completed most with her (its short text from the ask data; ties: the lower template number; the signature ask counts as template 6), one general line if none. Her Heart 4 scene has one passage (about 60 words) in 5 versions, one per worry (§4).
- **Voice:** voiced lines are partner short lines only and the enemy leader's lines. **Per romance option 24 voiced lines** (cap 24): dawn 9 (3 per set), reacting dawn 4, run end 6 (3 win lines by castle state, 3 loss lines by night, §9a), heart reached 5. End-of-night, Hang Out, "we lost a fight", A Quiet Word, advice and ask lines are text only. The keys are in `tools/voice/bark_keys.toml`. **Enemy leader: 3 voiced boss lines.** **Voice gate (L3):** 6 of Isolde's lines play to 3 testers; if 2 or more call them robotic, voice ships off by default (subtitles plus a short non-word sound), and Settings can turn it on.
- **Chats and scenes are text** with her talk puppet (§9).
- All voices are made with local TTS (Qwen3-TTS), from written descriptions, never cloned from a real person. Every voice is cloned from a **lively** reference clip of herself (a shout, a question, a small laugh and a warm aside, close to her normal pitch), never a calm flat one, so lines rise and fall instead of sounding monotone (`docs/pipelines/voice.md`). All voice files are made by one batch script from the string table. Writing is locked before voicing.
- Lines never block prep or fights. Text lines stay up for the reading time (§10); voiced lines `max(3 s, voice length + 0.5 s)` as their timer, under the reading-time rule (§10). Subtitles are always on.
- **Lord Malgrave**, the enemy leader, says a voiced line before each boss (Brannoc the Ram or Vex the Night Hunter on night 2, himself on night 4). His 8 Heart 3 lines (one taunt after each romance option's Heart 3) come after launch. A lost run plays the partner's run-lost line and keeps all bond.

**Scenes and the Gallery**
- Scenes are placeholders in the project files: `[ADULT SCENE: <who>, <context>]`. Explicit text is written outside Claude.
- **Heart scene shape:** Hearts 1-2 are SFW only (Heart 1 a talk; Heart 2 a first kiss). Hearts 3-5 each have a SFW setup and an `[ADULT SCENE: who, context]` placeholder: Heart 3, the first night together; Heart 4 *The worry*: her biggest worry comes to a head and she chooses to stay; Heart 5 *The oath*: she swears her shield to you, and this scene grants Sworn Shield.
- A heart or step earned during a night plays at the next dawn, before the dawn card. Never between fights. Skippable, about 3 min at most at Line display ×1, always replayable. You never lose a scene.
- **Hearts with no next dawn** (filled on night 4 or day 4, or in a lost run) play on the run-end screen, in the same order as dawn. What doesn't play there goes to the Gallery with a "new" mark.
- **Max 1 heart scene auto-plays per dawn and on the run-end screen.** Step chats never auto-play: they wait as sealed letters; open as many as you like. A heart's chat + scene count as 1 scene; a heart's chat never plays without its scene.
- **Run 1, day 2 dawn:** your partner's welcome chat (about 60 words, 2 replies, no bond) plays once, outside the dawn max.
- **Dawn order:** (1) the partner's oldest waiting heart (chat + scene), then stop; (2) else another romance option's waiting heart (lowest id), then stop; (3) else step chats wait as letters. Anything not played waits for the next dawn (and shows in the Gallery with "new"). A chat is skippable like a scene.
- The Gallery has a page per unit: bar, rewards, veteran colors, and every locked entry with its exact requirement. Its look (trophy room) is in §9a.
- No scene needs a difficulty level or Unlock Points.

**Two layers**
- The base game is SFW only: bonds, perks, chats, veteran colors, and SFW scenes (dialogue or fade to black).
- Explicit assets are in a separate content pack (built in M8). The game detects it on start. The Settings toggle controls it (§10).

**Content rules for all writing, events and art**
- Every unit is an adult. Every scene has clear, sober, enthusiastic consent.
- Bond never comes from captivity, debt, rescue-gratitude, ownership or magic.
- Never: anything that looks or reads as a minor; incest or step-family; non-consent or pressure; slaves, prisoners or spoils of war; mind control; monsters; real people; sex mixed with violence.
- Refugees and traitors are gameplay only.

**Art, writing and voice budget**
- **Per romance option:** 1 LoRA, 1 talk puppet (layered, 8 expressions, blink and mouth), 1 fight puppet unit (§9), 3 painted heart CGs (hearts 3-5) and 2 staged talk-puppet stills (hearts 1-2), 5 heart scenes (Hearts 1-2 about 250 words, 3-5 about 450), 5 heart chats (about 60 words each), 24 voiced short lines (12 words max each), 18 Hang Out text lines, 5 worries and 5 Heart 4 worry passages (text), 1 welcome chat (about 60 words), 2 Heart 5 recall sentences, ask and advice lines (text) + 1 signature ask, 1 TTS voice, 2 partner perks, a house color and arms. The explicit content pack comes after the SFW version (M8).
- **Per normal unit:** 1 fight puppet unit, a close-up crop, 2 veteran color presets, 2 step chats (about 40 words each). No LoRA: seed + fixed tags.
- **Shared:** class Hang Out pool (10 text lines).
- The art test (§11) builds option #1 to this budget first. #6–#8 get a normal unit's budget in M6 and the rest of a romance option's budget in M6b.

## 8. Tech (Godot 4, GDScript)

```
res://
  data/            # .tres: units, traits, effects, relics, buildings, castle works, enemy templates, enemy types, night effects, midnight bonuses, events, romance options, asks, bond rewards, partner perks, line sets, difficulty levels, RunFeatures, EconomyConfig
  scripts/
    core/          # RunState, GameLoop, RNG (own PCG32 + hash), SaveSystem, InputLog, Settings
    combat/        # CombatSim (headless, deterministic), units, BFS move-to-nearest-enemy, targeting, effects
    night/         # NightState, Company, Shop, copies, odds, gold, gold log, WaveGenerator, night effect and midnight bonus rolls, Bounty, asks
    castle/        # buildings, day shop, events, War Chest, castle states
    meta/          # unlock points, Castle Works, perks, difficulty, Assist, profile save
    bonds/         # bond points per unit, partner, partner perks, line sets, scene and reward unlocks, content-pack check
    presentation/  # field, puppets, talk puppet, juice, VoLibrary (no sim access)
  scenes/          # night (field, bench, shop, cards), day (hub, events), menus (title, settings, gallery, roll of arms, run end)
  art/
  audio/           # vo/<speaker>/<key>.ogg + vo_manifest.json (baked), music, sfx, ambience
  tests/           # GUT tests, property tests, combat and run sims, replay tests, ui/
  tools/           # asset pipelines, not exported (.gdignore): comfy/, art/, voice/, common/
```

**Systems**
- **WaveGenerator:** `(enemy type, night, fight, night effect, bounty, partner stars, difficulty, assist, seed)` → the same enemy board every time, within the fight's final budget (§3 budget order) and max enemies = planned level + 2.
- **Game loop:** `MENU → RUN_START → DAY → NIGHT_START → (PREP → FIGHT → RESULT [→ MIDNIGHT]) × F → NIGHT_END → DAY … → RUN_END`. Run 1 goes `RUN_START → NIGHT_START` (no day 1).
- **Data:** everything is a Resource (`UnitData` (with `role` and `short_name`), `TraitData`, `EffectData`, `RelicData`, `BuildingData`, `CastleWorkData`, `EnemyTemplateData`, `EnemyTypeData` with `counter_tags` and its one rule (stat bonus or jump), `NightEffectData`, `MidnightBonusData`, `EventData`, `RomanceData` (with `hub_spot`, `keep_slot`, `ask_row`, `partner_health_pm`, `partner_attack_pm`, `partner_2star_night`, signature ask, worries), `BondRewardData`, `PartnerPerkData`, `LineSetData`, `DifficultyData`, `RunFeatures`). All tables are in one `EconomyConfig`.
- **RunFeatures:** one resource that says which systems are on for each run number (§6). The balance grid always uses "all on".
- **TestOverrides:** one resource to force Night Effect, enemy type, Midnight Bonus, relic, partner, day plan, Castle Works ranks and start state. It can never load in a normal build (CI check).
- **Saves:** run and profile are saved separately. The run saves after every prep action, between fights and after each night's relic pick ("Run saved"). If the game closes during a fight, the fight replays from its seed with the board locked, so you can't redo the result. Assist lives in the run save and the input log. Property test: kill the game at a random prep action and reload; the event-log hash matches the same run with no reload.
- **Data checks (the build fails if broken):** each trait is buffed by exactly 1 Night Effect; the 20 hold 4+ units of every partner's Heart 3 trait and 2+ units costing 1-2 of every trait in play; every shipped romance option has every line in all 3 sets, 24 voiced lines, 2 perks, 5 heart chats, 5 worries (5 different starter traits), 5 Heart 4 worry passages, the 2 Heart 4 ask sentences, a welcome chat, 2 Heart 5 recall sentences, a signature ask, a `hub_spot` and a `keep_slot`; every normal unit has exactly 2 chats and 2 veteran color presets; Heart 3 traits follow the §7 rules for the shipped set (5: no trait more than 1; 8: every starter trait 1–2); the 4 run-1 relics exist and 3+ relics are *buy* relics; every unit has a `role` (melee or ranged; Cleric-only units ranged) and a `short_name` of max 10 characters; no two traits share more than 5 units; Royal Guard and Flame each have a 1-2 cost Knight; ability text ≤ 90 characters; dawn card ≤ 3 rows; Midnight Bonus, relic and event cards ≤ 120 characters; "Tonight:" lines ≤ 60 characters; only the 12 shared effects are used; every number in a marked GDD table matches the data.
- **String-table lint (build fails):** no player-facing string may contain a banned word (whole words only): "capped", "buff limit", "threat", "planned level", "tier", "trait count", "XP", "UP", "range", "proc", "aggro", "AoE", "DPS", "buff", "debuff". "UP" and "XP" are matched case-sensitive. Synonyms of a Glossary word also fail (castle health is always "castle"). The Glossary's "Shown" column says which words players see.
- **Word counts** (scenes 250 for Hearts 1-2 and 450 for Hearts 3-5, normal chats 40, partner lines 12) are a data warning at ±20%, not a build fail. A partner line over 12 words fails the build.

**UI tests** (`tests/ui/`):
- Fixtures (`fixtures/*.json`, a seed + moves) load states straight into the real scenes (`xvfb-run`, Compatibility renderer). Until a screen's art locks (L4/L5), its test checks node bounds only: clipped or overlapping text and text under its minimum (20 px decision text, 16 px names and flavor) at all 3 text sizes, the allowed text pairs and the colorblind ΔE check. After art lock it also compares golden PNGs at 1280×800 (≤ 0.5% pixels changed).
- Checks: the allowed text pairs (§9a); gold only in its 2 roles; one seal per screen; every price has the coin; a colorblind filter (protan, deutan, tritan) on every screen fails when two different state colors are closer than ΔE 20. The colorblind check compares these state pairs: ally vs enemy bar and ring, the 5 tier fields, the 8 trait fields, the 8 house fields; a pair is exempt when it also differs by shape, charge or hatching.
- Starts with 9 fixtures (full board 8 vs 10 + full bench + temp slot; all traits in play active; 0 gold; 999 gold; longest names at 150% text; tie-tick win; loss run end at castle 1; all tier-5 shop with focus; castle at 74% and 37%); every new screen and every UI bug adds one.
- **Focus map test:** each screen has a `focus_map.json`, made from the Godot focus neighbours by a tool (start focus; up/down/left/right/A/B target per element); a gdUnit4 test drives the `InputMap` actions and checks it, plus the "where focus goes" table (§4). A lint fails any code that reads raw joypad buttons.
- **Why-line test:** each why-line rule has one sim fixture that must give exactly that line.
- **Letter test:** each letter's seal, arms, name and portrait match its speaker.

### 8a. How a fight works (exact rules)
- 20 ticks per second, whole numbers only. Health and damage are whole numbers; percentages are stored per thousand. Positions are hex `Vector2i`.
- Hex index = row × 7 + column; row 0 is each side's front row, column 0 the left edge.
- **Unit ids at fight start:** your units by hex index (row, then column), then enemies by hex index. Summoned units take the next free id.
- **Two steps per tick:** every unit picks its action from the start-of-tick state; then all damage and healing happen together; then dead units are removed. Remaining ties: lowest unit id.
- **Attack timer:** `progress += attack_speed_per_thousand` each tick; attack when `progress ≥ 20000`, then subtract 20000.
- **Stats:** stars first, then Drill Yard on the base, then `final = base × (1000 + all % bonuses) / 1000`, rounded down, one multiply per stat. Use the `floor_div(a, b)` helper for every division that can see a negative number (a lint bans `/` there); use `posmod` for remainders.
- **Armor:** damage taken = `damage × 100 / (100 + armor)`, rounded down.
- **Moving (like TFT):** every unit targets the nearest enemy unit in range, else the nearest by steps (ties: shortest distance, then lowest id). BFS on the hex grid from your hex to the closest free hex next to the target; take its first step. Fixed neighbor order: E, NE, NW, W, SW, SE. With no path, go for the nearest enemy unit you can reach (fewest steps over free hexes; ties: lowest id). 1 unit per hex: if the next hex is taken, wait a tick; after 10 ticks of waiting, step to the free neighbor hex that is not farther from the target, by the same order. Two units wanting the same hex in the same tick: the lower id moves.
- **Boss signature rules** run inside the sim on fixed ticks (Brannoc's charge at tick 200, Vex's jump at tick 60, Malgrave's shield every 160 ticks), so skip to result and replays give the same result.
- **End of fight**, checked at the end of each tick, in this order: all enemies dead → **win** (even if your side died in the same tick); none of your units left → **loss**; tick 700 (boss 900) → **loss**.
- From tick 500: all damage +50%, burn included (Final rush, §4).
- **After a fight, in order:** result → castle damage → bond, ask and Unlock Points tally → gold (+5, +2 for a win, +8 for a Bounty win) → Midnight Bonus if `f = ceil(F/2)`.
- **End of night, in order:** night survived (+5 gold, +3 Unlock Points) → boss bonus → bench sold → relic pick (plus the Bounty relic pick) → "Run saved" → waiting hearts at the next dawn (or on the run-end screen if there is no next dawn).

### 8b. Same seed, same result
- **Own PCG32 and hash, written in GDScript**, with a locked-output test (fixed seed → fixed first 1,000 numbers).
- Separate random streams for shop, last night's units (first shop of nights 2-4), waves, Night Effect, enemy type, asks, Midnight Bonus, relics, events and combat. Every stream uses `hash(run_seed, stream_id, night, fight, retry_index)`; retry_index is 0 for normal fights and counts up with each final-boss retry and each Assist night retry. `night_seed = hash(run_seed, night)`.
- Only our own `randi` / `randi_range` in the sim. No AStar or Navigation nodes (use BFS on the hex grid).
- Stream states are saved between fights, so loading gives the same shop.
- Every run saves `seed + input log`. The **input log stores what each action did** (not the button), with timestamps, so remapping never breaks a replay. Each log has a data-version hash. A press counter checks "2 presses max".
- Nothing in `combat/` or `night/` reads `Settings` (static check).
- Automatic tests: (1) same event-log hash on Windows and Linux; (2) every saved playtest replays exactly; (3) property tests: prep actions never create gold; the night-end bench refund equals the gold paid for those units (a Hired 2★: 3 × cost); the War Chest never carries more than its cap on days 1-3 (and on day 4 if the day-4 cap is on); Night Effect, enemy type and asks are always valid (10,000 rolls per partner); max enemies holds; the stacking rule holds; Settings never change a replay; skip to result gives the same hash as watching; (4) sanity checks per sim batch: median fight 15–30 s, timeouts under 5%, nobody holds more than 300 gold.
- **CI prints `TESTS_RUN=<n>` and fails if fewer tests ran than expected.**

### 8c. Bots and big test runs
- **B0:** random legal moves. **B1:** buys the best board it can, Knights in front, ranged in back. **B2:** B1 + commits to a trait at midnight, uses Level Up, follows a day plan (§5 D3 plans), picks relics by score (the relic's D16 value, +5 if it is tied to a trait on its field) and partner perks from a fixed list, picks a random partner and always places her. **BT(x):** B2 forced to trait x.
- **B2-bond:** B2, but "if the highest-bond unit in the shop costs at most 1 more than B2's pick, buy and place it instead." B2-bond commits to the partner's Heart 3 trait at midnight and plays for her ask. D22 and D53 use it.
- **Bots compare, they don't predict.** Pick rates come only from human playtest logs.
- **Sim profiles:** run-1 (18 starters, run 1 features), run-3 (the 20, all features up to run 3), **full meta** (all Castle Works + best perk + relics 5-11), and Castle Works off. Each test says its profile.
- Night Effect test grid: (6 Night Effects that can roll + 1 "no Night Effect" baseline) × 7 BT(x) (traits in play) × 3 start setups (the night 2, 3 and 4 states: start level 4 / 5 / 5) = 147 cells × 2,000 paired single nights, run in parallel with `godot --headless`.
- **CI:** per commit, a 200-run smoke sim in ≤ 15 min. Nightly: the D94 20-unit test. The full grid and the run tests run as a separate big batch in ≤ 48 h. Balance goals are measured on Normal. Bounty is not in the main grid.
- **Sim speed gate:** the sim runs 10 fights per second per CPU core, and the full grid finishes in 12 h or less on 8 cores. If not: port CombatSim to C# or GDExtension, or shrink the grid.
- Full-run sim command: `tools/sim/run_parts.sh <name> 4 mode=full bot=B2 runs=2000 run_number=3 [level=N] [cfg.<field>=…]`; CSVs in `docs/`.

**Tuning order (each step on the profile before it):**
1. **Bot gate:** BT(x) for every trait in play on the fixed 20 with Castle Works off and on the full-meta profile, 2,000 runs each, so a weak bot is not read as a weak game.
2. **Close-fight band:** on B2, nights 2-4, 25-40% of won fights end with ≤ 2 of your units alive or after tick 500, when the Final rush starts (moves the normal-fight enemy budget of nights 2-4; boss power in step 3 moves only boss fights, so they never fight over one knob).
2b. **Castle pressure (D106):** if D106 fails, sweep the night base 1 / 2 / 4 / 5, then 1 / 3 / 4 / 5; keep the first cell that passes D106, D8 and D37, then re-run D101 and the Story+ test.
3. **Boss power** (D9 60-70%).
4. **Castle Works prices** (price-by-power test, real Drill Yard stat), then the **difficulty levels** on the full-meta profile (D44).
5. **Combined price sweep:** War Chest {20, 25, 30} × Treasury L1 {7, 8} × Treasury L2 {8, 9} × Barracks {18 / 24, 18 / 28}, with the day-4 cap off; only the best 2 cells then run with the day-4 cap on (this keeps the batch under its fight limit). With priced Level Up and the 2★ Hire, on the run-1, run-3 and full-meta profiles, 2,000 runs each. Never tune one price alone. Then D3, D11, D33, D40 (D3 and D33 with Castle Works off and on full meta).
6. **Partner levers** (D23 and the partner gate), then the 20-unit test (D94).

**Sweeps run in two stages.** Every sweep cell runs 2,000 paired runs to rank the cells; only the best 2 rerun at the N the §12 sample rule picks. Per commit, CI runs the 2,000-pair pilot; the large N runs only at tuning steps and gates. Before it starts, the big batch prints its fight count; over 13.8M fights (48 h × 8 cores × 10 fights/s) it fails with a list of tests by cost. Cut from the bottom: Level 4-5 tests first, then the full-meta profile of D3.

## 9. Art and voice pipeline

- **Tools in the repo, models on the dev PC.** ComfyUI and its models stay in the local install. `pipeline.toml` points to it. The repo holds the workflows (API format), recipes, scripts and docs (`docs/pipelines/`). Every step runs from a terminal.
- **Models:** WAI-Illustrious (SDXL) for all game art, workflow `illustrious_txt2img` (the `VN_Illustrious_txt2img_hires` graph: 28 steps, CFG 5.5, clip skip 2, ×1.5 latent hires). FLUX.2 klein 4B for edits that must keep the subject (expressions, poses, time of day, weather, damage, LoRA datasets). BiRefNet cut-outs. RealESRGAN anime ×4 for final size. See-through (ComfyUI) splits a locked-pose portrait into talk-puppet layers.
- **Sizes:** portraits 832×1216 → 1248×1824 + cut-out; field plates, the hub and CGs 1440×800 at 1× (2× masters); card art 1152×896 → 1440×1120.
- **Romance options:** one design reference → klein dataset (20–30 images) → one LoRA each (AI Toolkit, rank 16, on the same checkpoint), trained only on her approved bible images.
- **One fixed style prefix** (`tools/art/style.toml`) plus the house finish below.
- **Voice:** Qwen3-TTS, one designed voice per romance option and one for the enemy leader, made from written descriptions, never cloned. One batch script makes every voice file from the string table, so a changed line re-makes only that file. Each heroine has one lively reference clip; every line is cloned from it, several takes per line, keeping the take with the right words and the most melody. Mouth shapes come from the sound (Rhubarb Lip Sync, 7 small matte mouths, no big open mouth). Loudness: −18 LUFS per line, peak ≤ −1 dBTP, mixed on the Voice bus (Steam Deck is the reference). Voice descriptions use the ages in §7.
- **Locks:** the house finish (with the face and hair finish) and the style LoRA lock before L1 re-mock art. The checkpoint, style prefix, character LoRA settings and voice settings lock after the art test (L3, §11).
- **Provenance:** every generation logs workflow, graph hash, model, LoRA, seed, prompt and parent. Every shipped image passes a 6-question hand review (reads as adult, no child-coded items, content rules, no real likeness, anatomy, style). `check_art.py` fails the build on any unreviewed image in `art/`. Never use real-person LoRAs or voices.
- **Stand-ins:** until a unit's puppet exists, the game draws a simple code stand-in (shield shape in its house or trait colors, cost ring, plate). Nothing waits on art.

- **The fight is a painted 2D field**, seen from a high fixed camera: your wall and gate along the bottom, the board in the middle, the forest at the top where raiders come from. One field painting per place (2 bases: clear night and red moon); rain, storm, the pale moon, holy motes and banners are particles and a color grade over the clear base. No snow or fog in 1.0. Every field plate has a **calm stage**: the board area plus 20 px around it (x 180-1020, y 200-550; where it meets the wall at y 540-550, the wall wins) is painted low-detail, with no prop taller than 24 px and no grass-blade texture inside it; torches, trees and rubble stay outside.
- **The living wall:** the field from y 540 to 800 is one shared painted wall layer (wall, wall walk, wall foot and yard) with the gate in the middle and the bench on the wall walk. The house banners of every heroine on your board tonight hang from it (drawn in code from the SVG arms, small sway). 3 overlays follow the castle states (§3): Damaged (cracks, one fire), Breached (broken merlon, smoke, sagging gate), and gate broken open (only on the loss run end). Strong = whole. It is the same layer on every field plate. The castle shield in the HUD shows the same states.
- **Units are 2D cut-out puppets** made from the same painting as their card (the unit "bible", §9a), about 112-140 px tall at 1280×800 by a fixed height chart (before the row scale), adult proportions (no chibi). Each fight puppet is 6-8 parts (head+hair, torso, front arm+weapon, back arm, cape/skirt, legs) on one shared Godot skeleton: idle breath, hair and cape sway, a hop between hexes. Key poses it snaps to: the 8 romance options get 4 (strike, cast or shoot, hurt, win); the other 12 units get 2 (strike, hurt; their cast is the strike pose + an effect). A key pose is a masked repaint of only the parts that move (arms, weapon, torso tilt) on the same rig, made from the bible, not a whole new sprite. Feel comes from code (§9a juice). Enemies: shared bodies, 2 silhouettes per type (each with strike and hurt), a charge on their shield, juice from code. The 3 bosses get full puppets and their own effect. No frame-by-frame animation, no 3D unit models.
- **Unit readability:** one outline shader on the whole unit (2 px sable; 3 px in High contrast). Foot ring + shadow: yours = round blue ring with a linen edge, enemies = spiked red ring. Plate over each unit: 1-3 star lozenges (linen with a sable edge), HP bar 56×8 px on a sable backing (yours: linen fill in a 2 px blue frame; enemies: red fill with sable notch ticks; thin tick every 300 HP, thick every 1,000 HP, max 10 ticks), a 3 px blue mana strip under it, the elite "!" pennant. Your partner also gets her full arms in miniature (16 px, rose edge) at the left end of her plate, in line with the stars. A plate is max 56 px wide and 24 px tall in total (stars, arms and the elite "!" sit inside that box), so plates on next-door hexes never touch. Night rim light in the moon color. Dark-clad units get a per-unit value lift (+15%) in the shader, not a second painting. Units draw in row order (back rows first); all plates sit on one top layer above the head; the 56 × 24 px plate box and the row spacing make sure no plate covers another plate (§4 row rule). Damage numbers: linen with a 2 px sable outline (crits bigger); heals: linen with a "+" and a green ▲. Rings, bars, stars and outlines sit on a layer the night grade never touches.
- **One house finish** on every painted image (field, hub, portraits, cards, bosses), as a fixed ComfyUI step after generation: img2img at 0.2-0.3 with the one style LoRA (portraits and bibles: face and hair masked out, 0.2 max elsewhere), a gradient map to the 17-swatch master palette (the 13 UI and heraldic colors of §9a + 4 earth tones: loam `#5B4632`, ochre `#A8843F`, moss `#5E6B3A`, slate `#4A4F57`) on backgrounds, props and buildings (never on skin), a baked sable outline on buildings, cards and portraits (not on fight units), and the linen cloth grain at 6%. Faces and hair get a banded finish: 4 values, 2 px ink lines at the talk-puppet 1× size, no airbrush; fight puppets get only the unit outline shader. `tools/art/check_palette.py` sends an image back if more than 10% of its pixels (skin and hair masked out of the count) are further than ΔE 12 from every master swatch. **The house finish workflow (with the face and hair finish) and the style LoRA are locked before L1 re-mock art.** All art uses one key light from the top-left (10 o'clock); `lineup.py` flags any unit lit from the other side.
- **Unit bible (anti-drift):** each unit has one approved full-body painting, its house colors and one silhouette prop. Each bible is made in one rig pose: 3/4 view facing right, limbs and weapon clear of the torso, cape behind the legs. Hidden parts are inpainted into a layered PSD; the fight puppet is cut from it. Card crop and talk portrait are masked edits of the same bible. Every pose, expression, card crop and talk portrait is a masked edit of the bible, never a fresh generation. A romance option's shop card art is a crop of her bible. Heart CGs use her character LoRA trained only on her approved bible images; `lineup.py` face mode compares each CG face to her bible. `lineup.py` face mode runs on all 3 painted CGs of a heroine before any of them ships. A Heart 3 or 4 CG that fails twice is staged with her talk puppet (like hearts 1-2). Heart 5 is never staged: it gets a new bible-locked inpaint pass. After each new unit, `tools/art/lineup.py` renders all finished units at 120 px on the field and as grey silhouettes; any unit that stands out from the set, or that can't be told apart by silhouette, is redone. The 8 heroines must differ in build, hair shape and posture, and in height by a fixed chart (112-140 px in the fight); older heroines (Astrid, Greta) have mature faces.
- **Voice ledger:** `audio/voice_ledger.csv` lists every voiced line (id, speaker, trigger, text, take status); cap: 24 lines per partner (§7) + Lord Malgrave 11 (3 in 1.0; his 8 Heart 3 taunts after launch). Brannoc and Vex are not voiced; each has a short roar sound. New lines go over the cap only by removing one.
- **Art ledger:** `art/ledger.csv` lists every painted asset (id, screen, status, bible id). Default cap: 20 unit bibles; unit poses 8×4 + 12×2; 4 enemy types × 2 silhouettes × 2 poses (strike, hurt); 3 boss puppets with 4 key poses each + 3 boss portraits; 2 field bases; the wall layer + 3 overlays; 1 hub painting + 5 building layers (Treasury and Barracks × 2 levels, Chapel) + 4 Castle Works props with a rank-2 piece each (stone ring, strongbox, tax cart, practice yard) + 2 scar overlays (smoke+scaffold, masons); 8 talk puppets (parts exported at 2× the heart close-up, 200 px face; the fight puppets of the 8 heroines are exported at 2× their hub size, ×1.4) + 8 off-duty layer sets (reserved; after launch, §11); 4 talk backgrounds; 1 title painting (without the partner); 24 heart CGs (hearts 3-5; the 6 Heart 3-4 CGs of #6-#8 are painted only after the 15 of #1-#5 pass, §11); 20 card crops (from the bibles, not new paintings). Event pictures are charges or bible crops; heroines' talk objects are SVG or a crop of her bible. A new painted asset goes in only if one goes out, or if it can be an SVG or a shader instead. Jorn can lift the cap.
- **Day hub:** one painted daylight panorama of the castle yard. Each building has its level layers (level 0 = one shared empty plot; level 2 = level 1 + a banner or add-on overlay). Each Castle Works rank adds its prop (§6). Dawn and dusk are a Godot color grade, not new paintings. "The castle remembers": one smoke+scaffold overlay on the wall section if you lost 6+ castle health last night (Heal Castle adds a masons overlay), and last night's house banners hang as small pennants on the keep's lower wall; the upper keep holds only Heart 5 banners (`keep_slot`). Tonight's Night Effect shows as a sky hint (particles + a grade, not a painting).
- **Talk scenes:** the partner is a **Godot layered puppet** from her locked-pose portrait (See-through layer split, ~23 parts): breathing, blink, small head turn (about 15°), hair and cloth sway, mouth swaps between 7 small drawn mouths picked by the sound of each line (Rhubarb Lip Sync), 8 expressions. All 8 heroines use this puppet; there is no Live2D (Jorn: no rigging). Talks use **4 shared painted backgrounds** (wall walk at dawn, sick hall, library, her quarters at night) with her house-color light and one object of hers; the puppet takes 35% of the background's grade + a rim light. The blurred hub is never a talk background. "Off duty" pose (armor off, hair down, from Heart 2) comes after launch (§11): a layer swap on the same rig (armor layers hidden, 1 painted hair-down layer).
- **Heart CGs:** hearts 1-2 are staged with the talk puppet, closer (face at least 200 px), on her quarters background plus one object of hers; the Gallery keeps an engine still of each as its picture. Hearts 3-5 are painted CGs. `[ADULT SCENE: heroine + player, heart 5, her quarters]` lives in the same frame; with the content pack off it is a fade-to-black card in her house color.
- **Relics, Midnight Bonuses, trait and enemy marks** are heraldic charges (SVG from `make_heraldry.py`), not AI paintings.
- **Title:** one painting of the wall walk at dusk with 8 empty banner hooks (no painted banners), raider torches in the forest (the fight camera turned around); your last partner (Isolde on first launch) is placed on it as her talk puppet in Godot. Menu: Continue (the seal; New Run when there is no save), New Run, Roll of Arms, Gallery, Settings, Quit. Built in look step L5 (§11). After her Heart 5, a heroine's full house banner is drawn in code from her SVG arms on her `keep_slot` hook (a fixed slot per heroine) on the title and on the hub keep, not in the field's pennant strip.

## 9a. Look and UI

**Heraldry.** The UI is made from the castle's own banners, shields, pennants, linen sheets and wax seals. Square or cut corners, hard flat shadows, no glow, no see-through boxes. Titles in Grenze Gotisch (28 px and up, words only, never numbers); everything else in Alegreya Sans. **Numbers are always plain digits** ("Night 2", never "Night II"). Style guide: `docs/look/ui-style.md`.

**Colors: two kinds.**
- **System colors** (each one meaning, used only in HUD chrome): gold `#E3B53C` = money (coin, gold amounts, prices) and the focus stitch, nothing else; red `#B5262F` = enemy, damage, danger, Start Fight seal; blue `#2C5AA8` = your side, mana; rose `#C9577A` = bonds and hearts only; sable `#17141B` and linen `#EFE7D4` = the neutral cloth and ink.
- **Heraldic fields** (traits, houses, tiers) are always shown as a shield with its charge, never as a bare color. No trait or house uses a gold field or the system red. Cleric = linen shield with a sable chalice; Flame = tenné `#C4682B`. The 13 UI and heraldic colors are the 6 system colors, tenné, green `#2D7A4C`, purple `#6D3F8A`, murrey `#7B2D4F`, navy `#1F2E5A`, ice-blue `#3E78A8` and tier-1 grey `#A9AEB6`; with 4 earth tones they make the master palette (§9).
- **Hatching** (Petra Sancta lines: red and murrey vertical, blue horizontal, navy double horizontal, ice-blue dotted horizontal, green one diagonal, purple the other, tenné cross-hatch) is on by default for house arms, trait banners and tier card fields, so no field relies on hue alone. Foot rings skip it (they differ by shape).

**Allowed text pairs** (checked in CI): sable on linen 14.8:1; linen on red 5.0, on blue 5.4, on purple 6.3; linen on green only at 24 px bold. Tenné: sable text only. House names: sable on a linen strip with a house-color edge (also in the talk Log). Cost shields: linen with a sable numeral on every tier. Never: gold text on linen (write sable digits after a gold coin), any text on rose, text on tier-1 grey (tier 1 field = `#A9AEB6` with sable text). Red, blue or purple shapes on sable always get a linen or sable keyline.

**Focus:** one look everywhere: a 3 px gold stitched line with a 2 px sable keyline. Never a gold fill. Cards, pennants, seals and menu rows also lift 6 px (no scale). On the field: a stitched hex outline and the unit's foot ring brightens, no lift. On the hub's building panel: a 6 px drop shadow. It must pass 3:1 against both neighbours on every field and on the art (CI).

**Shop tiers** (card field + shape + pips + 22 px cost numeral in a shield with the coin): 1 grey, 2 green with a bend, 3 blue with a chevron, 4 purple with a saltire, 5 **ermine** (linen with sable ermine spots).

**Traits:** badges from `docs/look/heraldry/`: classes = colored shield with a linen charge, origins = linen shield with a colored charge; the trait step = number of charges. Inactive = sable with a linen outline.

**Houses** (no house field uses gold or the system red; gold may appear only as a small charge or line):

| Heroine | Arms |
|---|---|
| Isolde Varn | blue, a linen watch-tower with a star on top, linen chief |
| Maren Ashby | murrey `#7B2D4F`, a linen open book |
| Greta Rook | sable, a linen rook (bird), a tenné border |
| Elodie Marsh | linen, wavy blue base, a blue lily |
| Seraphine Vale | purple, a linen flaming sword, linen border |
| Wren Halloway | navy `#1F2E5A`, a linen portcullis, a linen wren in chief |
| Kestrel Dunmore | per bend green and tenné (1 px sable line on the split), a linen kestrel |
| Astrid of Eastmarch | linen, an ice-blue `#3E78A8` snowflake, ice-blue chief |

Dark house fields (blue, navy, murrey, purple, sable) get a linen keyline on sable backgrounds. `make_heraldry.py` is updated to this table; every mark is re-checked at 24 px in grey-scale. Each romance option has her house color and full coat of arms, shown on her card (her name in sable on a linen strip with a house-color edge, 32 px arms, heart pip "♥2"), her plate in the fight, her wall banner, her letters' seal, her talk banner and her Gallery page. Her mark is always her full arms in miniature. House charges never reuse trait charges.

**Enemy charges:** Lord Malgrave's arms are sable and red with a horned helm; every raider carries his paint. Each enemy type has one charge on its shield, on its next-wave ghost and on the dawn card with its rule in one line: Raiders = axe, Engineers = hammer, Ambushers = leaping hare ("Ambushers: jump to your back row"), Shieldwall = tower shield.

**One red wax seal per screen** = the one main action (letters' small wax seals on the dawn tray are a different object and don't count) (prep: Start Fight; hub: Start Night; run end: One more run; title: Continue, or New Run with no save). Every other action is a pennant, with its price ("Build · ◉10"). CI fails a screen with two seals. Every seal and pennant shows its button glyph; in runs 1-3 the word sits next to it ("X Reroll", "Hold Y Sell").

**The purse rule:** on every screen where you can spend (prep, hub, events), the purse sits bottom-left: coin + gold (52 px), income in 20 px linen (prep, two lines: "Lose +◉5" / "Win +◉7"; hub "Tonight +◉8 pay" and "◉12 stays home" over the War Chest), and the preview on focus ("◉23 → ◉13", "Bench sells for ◉9" (free and Refugee units count 0; a Hired 2★ counts 3 × cost)). Every price has the coin glyph; UI text never says "Xg". A card you can't afford: art darkened 50%, red border on the price shield, focus line "Need 2 more gold". Gold rewards on events, letters and reply pennants also show "◉X". Unlock Points use a blue **key** icon, never gold or the coin.

**Rose is never a text color.** Bond text is linen on sable or sable on linen, with a rose ♥ glyph.

**Number format:** fractions always "3 / 4" with spaces.

**One bond format everywhere:** "Heart 2 · 44 / 100", with "+28 this run (max 40)" in small text where the run matters (run end, Units tab). Hearts 1-4 fill the 4 quarters of her shield in her house colors with a rose stamp; Heart 5 colors her charge (the same on the heart moment and in the Gallery), never gold.

**Help line:** one linen strip, 20 px, max 80 characters, that says what the focused thing is and why you'd want it, ending with its buttons: "Dario · ◉2 · Flame 2 / 3: one more turns it on · A buy · Hold A carry". It covers every number with no word next to it (odds, level pips, heart pips, fight shields). On prep it sits under the Night ribbon; elsewhere bottom-left above the purse. Always on. From run 4 it drops the button legend (setting: "Help line buttons").

**Player words:** the string lint (D75) also bans "XP", "UP", "range", "proc", "aggro", "AoE", "DPS", "buff", "debuff". "UP" and "XP" are matched case-sensitive. The Glossary's "same thing" column lists the words the lint fails (castle health is always "castle"). Every shown Glossary word has a help-line sentence.

**Juice ladder** (one data table: step, ms, sound id, reduced-motion version). Only one Big moment per screen: if two land at once, the second plays as Good.

| Step | When | What | Reduced motion |
|---|---|---|---|
| Routine | buy, sell, place, reroll, lock | a move under 150 ms + a sound; coins fly between card and purse with a clink | instant move, sound stays |
| Good | fight won, 2★ made, trait reaches a new step, bond +1, night pay, "Bench sold" | stamp + count-up; 2★: units fly together, star stamp, low chord (300 ms); trait step: banner drops a notch and a charge stamps on; win stamp pitch rises one step per win in a row tonight (max 5), and the WIN stamp always shows the streak as pips (max 5) | stamp becomes a fade, sound stays |
| Hurt | castle loses health | gate thud, "-6" flies to the castle shield, shield shakes once; flash only on the shield (never full screen) | "-6" pop only |
| Night start | before the night's first prep | enemy entrance beat (0.6 s, once a night; A skips) | fade |
| Big | 3★, trait top step, heart reached, boss beaten, run won | her (or your) house banner unfurls full height behind the board (trait top step: that trait's banner; heart reached: on the calm screen where it plays, never in prep or a fight), hit stop 2-4 frames; a voiced line on heart reached and run won, a sound on the others | banner appears, no unfurl; sound and line stay |

Fight juice (code, no art): windup 4-6 px over 0.08 s then lunge 10-16 px in 0.06 s; squash 1.1×0.9 on landing; white hit flash 2 frames on the unit only; hit stop 2-4 frames only on crits, abilities and kills; camera shake only on boss hits and big spells; one slash smear per weapon type; death = hurt pose + flash + dissolve; hex move = hop. Fight start: each active trait banner in the column unfurls (220 ms) and the units that count for it show its charge for 400 ms. Flash cap: at most 3 white hit flashes start per second on screen (also at ×2); extra hits get a 1-frame tint instead.

**Night palettes:** each Night Effect is 3-4 colors + one grade on the field and the wall (house banners and units get 35% + a moon-color rim light). The UI never changes color. Iron Rain = rain; Hunter's Moon = pale moon; Storm = storm; Holy Night = holy motes; The King Rides Out = banners and torch line (all on the clear base); Blood Moon = red moon base; no Night Effect = clear.

**Screens (layouts in `docs/look/ui/`):**
- **Heraldry card template** for 7 screens: new this run, partner perk pick, random event, night start, Midnight Bonus, relic pick, boss intro. A banner from one rod, a picture slot (a charge, or a portrait for boss and event), text up to 120 characters that starts with what it does in one plain sentence ("Your archers deal +20% damage tonight.") and flavor after, up to 4 pennant choices, one seal. Midnight Bonus and Night Effect cards have no choice: one "A · Got it" pennant, then they shrink to a corner icon. Cards that wait for A ignore A for their first 0.4 s. The Midnight Bonus card shows the steward's arms as a charge at the top. Relic pick: 2-4 banners drop from one rod 120 ms apart; the picked one gets the seal, the others roll up. Boss intro: Malgrave's banner drops over the forest, your partner's banner rises from the wall, his voiced line, the Bounty state between them ("Bounty: off · change it in prep"); it opens the boss fight's prep. Event cards wait for A.
- **Dawn: sealed letters.** Waiting step chats lie on a sable tray as folded linen letters (6 per page; D-pad right moves between letters, and D-pad right on the last letter of a page, or R1 / L1, turns the page, "+2 more"), each closed with a wax seal: a romance option's house seal, or a normal unit's first class badge. Tap A breaks the seal (crack sound, 120 ms; reduced motion: fade) and it opens as a linen sheet: her name in Grenze Gotisch, 20 px text, 2 pennant replies. Unread letters stay sealed on her Gallery page (the "New" mark). **A heart never comes as a letter:** her seal turns rose and pulses once, and the full talk scene opens. Letter = small, scene = big.
- **Talk scene:** knee-up crop of the puppet, her face (crown to chin) at least 130 px, on the right 45%; the text box on the left (x 60-700), growing upward, never over her body. A = next line or pick the focused reply; L1 = Log (last 30 lines, each name on a linen strip with a house-color edge); X = Auto (waits the reading time, §10, × Auto speed: slow ×1.5 / normal ×1 / fast ×0.6; Auto speed is the only setting that may go under the reading time); hold Y = Skip to the replies (seen scenes skip fully); B = leave ("Leave the chat? It stays in her Gallery to play later."). Chats and scenes give no bond (§7); the reply only changes her answer. Events that give bond (A Quiet Word) show it as a "♥+5" that flies into her heart pip. Leaving a heart scene with B keeps the heart and its reward; the scene is added to the Gallery with a "New" mark. Replies are pennants with focus, never labeled A/B.
- **Heart reached:** at the next calm screen (night end or hub), never in prep or a fight: 1.2 s, her banner unfurls, the next part of her arms fills in her house colors with a rose stamp, "Isolde · Heart 3 · Plays at dawn" (also from Hang Out; on night 4 and day 4: "Plays at the end of the run" if it is first in the dawn order, else "Added to her Gallery"; at Run over the first waiting heart in the dawn order shows "Plays now" and the others "Added to her Gallery"), her voiced line. It stays for at least its reading time (§10). Two hearts at once play in a queue; A skips.
- **Day hub:** the painted yard is the menu. The Castle tab is the painted yard. Each buy is a place: buildings, **the gate = Heal Castle, the watchtower = tonight's waves (free, a look only)**, and **your partner standing in the yard** (her fight puppet at ×1.4, by her yard spot, `hub_spot` in data): A on her = Hang Out with her ("Hang Out · ◉3 · Heart 2 · 44 / 100"); Hang Out with other units stays in the Units tab. Focus moves left to right by screen position; up/down goes to the dawn card and the Castle/Units tabs (top-left; the castle shield stays top-right). On focus a place shows place + action + price, and the next price when it rises ("Gate · Heal ◉5 · 22 → 28 · big fight up to −15"; the number = 2 × night base + full threat of the previewed wave, Bounty off; after one Heal: "next ◉8"). At full castle the gate pennant greys: "Castle is full". **Hub zones (1280×800):** dawn card x 880-1270, y 90-330; building banner x 880-1270, y 340-600; Start Night seal with its War Chest line bottom-right (x 1000-1275, y 660-800); purse and help line bottom-left. The dawn card and the building banner never overlap. A builds; after a buy the place shows "B Undo · +◉6". Undo works for Build, Heal Castle, Hire and Hang Out (§5 rules). Hire lives only in the Units tab (from run 2); each row shows "Hire 2★ · ◉5". A place at its daily limit shows "Done today" and greys its pennant; one with uses left shows "1 left today". No undo pennant after a Hang Out that filled a step or heart. On the hub the run track sits top-centre. Start Night is the seal, with the War Chest line under it ("Carry ◉25 → tonight +◉8 pay · ◉12 stays home", §3). Start Night plays a 1.5 s beat (light drops to dusk, the gate seal stamps shut, cut to the field; A skips); dawn is the reverse.
- **Partner pick:** "Next: Heart 3 · win with Isolde + 3 Knights"; "Best: Level 2 · Next: Reroll ◉3"; "Suggested for run 1" is a linen tag; locked rail shields say "Story coming soon", never a price.
- **Run end is the partner's screen.** Left: your partner on her banner with her voiced line and the hook line under it. Loss lines: 3 sets (fell on night 1-2, on night 3, or on night 4). Win lines: won Strong, won Damaged, won Breached. Right, max 5 rows: (1) result: win "The castle held. Dawn of day 5." plus the opened rung ("Level 3 open with Isolde: Reroll ◉3") / loss "The gate fell. Night 3. Lost because: ..." (that fight's rule line); (2) "Unlock Points +38 → 112 · Next: Walls 2, 80 points" (names the next buy, §6; a bar with a tick at every price; crossing a tick stamps a key: "Can buy: Walls 2"); (3) her next heart with its task; (4) top bond; (5) one run badge (a fixed list of about 20, e.g. "Boss beaten with no castle lost", "Held with 3 Knights", "Held Strong"; you get the first one you have never earned, else the rarest; a new one shows a "New" tag). Gold "earned 268 · spent 261" is behind More. After a lost run on runs 1-3 (until the first win; an Assisted win counts), a pennant offers "Next run with Story help?" (§6). Focus starts on the One more run seal; the Story help pennant is one press up. **Win art:** the living wall in its end-of-run state, at dawn, all tonight's house banners up. **Loss art:** the wall's gate-broken overlay at dusk. One more run is the seal.
- **Roll of Arms (what Unlock Points buy):** row 1 = Castle Works (a shield per rank), row 2 = relics, row 3 = starting perks. A shield not bought yet is blank with its key price and "can buy" / "need 13 more"; buying paints it in with a stamp and adds its prop to the hub.
- **Gallery = trophy room:** her real arms, shown at first as a sable shield with a linen outline of her charge and the quarter lines (so Greta's sable field still shows each step); hearts 1-4 color the 4 quarters, Heart 5 her charge. Before Heart 5 her charge stays a linen outline, so you see what is still missing. 5 CG slots (240 px wide) under her arms; a locked slot shows the CG as a sable silhouette and the exact task. After a heart scene: the CG full screen for 1.5 s, then "Added to her Gallery" as it flies into her shield. Her "Best win" charges (one per difficulty level, §6) sit on her banner. A "Roll of deeds" page keeps every run badge you earned.
- **Run track:** a ribbon of 4 night shields; each past night is stamped with the castle it lost ("-12") or a clean linen shield if none. Shown on the hub, night end, run end and the title's Continue.
- **Run over** (final boss beaten, or castle at 0): fight result → the heart-reached queue (the first heart in the dawn order says "Plays now", the others "Added to her Gallery") → only the first waiting heart's talk scene, in the dawn order (max 1, §7) → run end. The other waiting hearts go to the Gallery marked "New". No night end card, relic pick or "Run saved".
- **Beat order.** Night end: last fight result → refund beat → heart reached (queue) → relic pick → one night end card: "Night held +◉5 · Boss +◉5 · Bench sold +◉9 · Run saved. Good place to stop." (only the lines that happened) with the run track. Her end-of-night line (text) sits on the night end card under her portrait; on the first night end of a run the hook line takes its place. Dawn: sealed letters / heart scene → dawn card (Night Effect, her ask, last night) → perk pick (day 3) → random event (if any) → hub. On run 1 day 2 the welcome chat comes first. Midnight Bonus shows after its fight's result.
- **Every screen ships with the states that can happen to it:** empty, locked, can't afford, max, saving, error ("Could not save. Try again."), controller lost (game pauses: "Connect a controller or use the mouse"), first launch with no save.

## 10. Settings and accessibility

Based on the Xbox Accessibility Guidelines and the Game Accessibility Guidelines: separate volume sliders, full button remapping, text size, never color alone, reduced motion, hold-or-tap options.

**Where and how**
- From the title menu and the pause menu. **Start always pauses** (in the day, in prep and in a fight; in a fight you can't change the board).
- First launch asks 3 things: text size, adult content on/off (only if the content pack is there) and volume. Everything else uses defaults.
- Saved in `user://settings.cfg` (Godot `ConfigFile`), separate from saves. Settings only change how the game looks and feels, never the fight math, so replays stay valid. Nothing in `combat/` or `night/` reads Settings. (Assist is part of the run, not a setting, §6.)
- **Auto-pause** when the controller drops ("Connect a controller or use the mouse"), the window loses focus or the Steam Deck sleeps.

**Audio:** master, music, sound effects, UI, ambience and **voice** sliders (0–100). Voice on/off (default from the L3 voice gate, §7). Mute when the window is not focused. Subtitles for voiced lines are always on.

**Video:** windowed / borderless / fullscreen; resolution; VSync; FPS cap (30/60/90/120/unlimited). **There is no UI scale setting:** the canvas always scales to the window height (base 800 px), so the layout is the same on every screen. Text size is how players grow text.

**Controls**
- Remap every button, on controller and keyboard/mouse, with conflict warnings and "reset to default". All inputs are named `InputMap` actions.
- Button icons: auto (Steam Input), Steam Deck, Xbox, PlayStation, Nintendo, keyboard. Confirm is always the south button.
- Stick deadzone; cursor repeat speed; vibration on/off.
- **Holds** (sell, Start Fight, Start Night, Skip): one hold time 0.3-1.0 s (default 0.5 s), or press twice instead within the press-twice window 0.5 / 1.0 / 1.5 s (default 0.5 s) (see Holds, §4).
- Level Up trigger pull: 30-90% (default 60%).
- **"One hand (right)" preset:** face buttons + right stick; the right stick moves the cursor (6 hex directions); R1 cycles zones; R3 opens the radial (shop, bench, field, Level Up, traits panel, Shop chance); Start = pause; R2 as in the default map; holds become press-twice.
- **"One hand (left)" preset:** the left stick moves the cursor; D-pad down = A, right = B, up = X, left = Y; L1 cycles zones; L2 takes R2's role (press twice: Start Fight / Start Night / skip; tap in a fight: cycle speed); View = pause; L3 opens the radial (shop, bench, field, Level Up, traits panel, Shop chance); holds become press-twice.

**Gameplay**
- Fight speed ×0.5 / ×1 / ×2 (×2 is the default from run 2).
- Prep timer: off, 75/35 s (default) or 90/50 s. Always soft. At 0 the ring turns red and pulses once; the help line says "Ready? Hold R2 to start." Nothing starts by itself.
- Fight result: auto (2 s win / 3.5 s loss) / longer (4 s / 6 s) / wait for A (§4). This sets the result's own timer; Line display time (Reading time, below) sets its reading time, and the result stays up for the longer of the two. Either one on Wait for A waits for A.
- Auto-place on/off.
- Help line buttons: on / off (on in runs 1-3, then off).
- **Her advice** on/off (on for runs 1-5, §7).
- Confirm pop-ups on/off for: selling a 2★+ unit, losing the 10th bench slot unit.
- Partner lines: all / fewer (dawn and run end lines only) / off.
- "Show tips again". Tips page in the pause menu.

**Accessibility**
- **Text:** body 20 px, nothing under 16 px at 100% on 1280×800. Text size 100/125/150% grows only the panels that reflow (talk box, letters, side panel, the Heraldry cards); it never grows shop cards or the board (shop cards switch to short names, below). Every text size is screenshot-tested at 1280×800 in CI. Text you decide with in prep is at least 20 px; 16 px is only for names, flavor and the heart-task and ask lines (their count is 20 px, and the full line shows in the help line at 20 px on focus). At Text size 125-150%, shop cards use short names (max 10 characters) at 20 px.
- Subtitles always on, following Text size, with the speaker's name, on a sable background: off / 50% (default) / 90%.
- **Color:** the default is safe for color-blind players (lightness, shape and hatching, §9a). The 3 color-blind modes (protanopia, deuteranopia, tritanopia) only remap field accents (foot rings and the heal ▲). Traits, unit cost and buffs always also have a charge, shape or ▲.
- **High contrast:** 2 px linen keyline on colored banners and seals, HUD text on linen or sable at 7:1, text on colored fields gets a 2 px sable outline, the field dims 40% behind the HUD edges, unit outlines 3 px, empty hexes and bench slots get a 2 px linen line.
- **Motion:** screen shake slider 0-100 and flash strength slider 0-100, separate from Reduced motion.
- **Reduced motion:** hop → 120 ms slide, no squash, lunge 4 px, banner swing → 100 ms snap, seal stamp → fade, the refund walk-out → fade, her cut-in off, puppet breathing and sway stop, background sway and particles stop; combine shake → none; heart seal pulse → none; coins → one pop at the purse; Start Night light drop → cut; relic banners → appear together; enemy entrance beat → fade; Final rush grade → none. Blinks, mouth and hit stop stay. Reduced motion is a column of the juice table (§9a); CI fails a juice row with no entry.
- **Reading time (one rule):** every timed text stays up `max(its timer, (1 s + 0.3 s × words) × Line display time)`: the fight result and why line, the heart-reached banner, the hook line, letters, talk-scene Auto and partner lines. Fixed-length beats (gate beat, refund walk-out, entrance beat) are not on this list; the first refund beat holds on her until the hook line's reading time ends (§3). Line display time: ×1 (default) / ×1.5 / ×2 / Wait for A. Talk-scene Auto speed (§9a) is the only setting that may go under the reading time. Voiced lines stay at least the voice + 0.5 s.

**Content**
- **Adult content** (only shown if the content pack is installed; off by default): off = SFW versions of every scene and Gallery entry. Turning it on asks once to confirm you are 18+.
- Skip scenes automatically (also skips chats; they stay unlocked in the Gallery).
- Hide the Gallery from the title menu.

**Language:** English at 1.0. All UI text and lines are in a string table, so translations later need no code changes.

## 11. Build order

No time limits: we just build. Each step is done when its check passes. Numbers and data can always change.

**Built so far (code paused until Jorn restarts it):** the fight sim and controls (M1), one night by hand (M2a), bots and the run sim (M2b), the day, bonds and first-run setup (M3), the full run with bosses, Bounty and relics (M4), the meta game (M5: Unlock Points, perks, difficulty; its unit unlocks give way to Castle Works, D94) and romance part 1 (M6: partner perks, Heart 5, Gallery, content pack). This GDD changes some of that code; the game track below does those changes first.

**Builds for Jorn (D80):** no build goes to Jorn until it has the painted field with the fight units and wall of gate 1, the Heraldry UI, and the tutorial run (run 1 with its tips, §4, §6).

### Game track (G)
1. **G1 Data-only fixes:** the fixed 20 units (8 cut units switched off), the price pack (§5), Hire 2★, War Chest, partner levers, Night Effect shape, numbers synced to one source (CI check). Run tuning steps 1-5 (§8c; D3 without the romance-day plan).
2. **G2 Human gate:** 5 testers (3 new to autobattlers, 1 who buys adult strategy/VN games, 2 on a Steam Deck) play 2 full runs with stand-in art plus the **hook slice**: the refund beat (with the dawn grade and her wall banner), the fierce cut-in, ask templates (1) and (3) on from run 1, and text dawn reactions (outside testers can play stand-ins; D80 is only about builds for Jorn). Log timestamps. **Pass:** 3 of 5 start a 3rd run unasked; the average night takes 6.5-9 min (new players up to 10) and no night goes over 10.5 min (D1); 4 of 5 can say what one day buy did that night; first prep ≤ 75 s on a pad; 3 of 5 name the partner unprompted; 3 of 5 say rebuilding felt fresh. Also log whether testers open the Gallery or a heart scene unasked. If it fails, fix the loop before any new content.
3. **G3 Core systems:** Castle Works (Roll of Arms, toggle, hub props, run-end next buy), the per-partner climb, her asks (5 templates + signature, fierce cut-in), Assist with Story+ and the night retry, Night Effect checks, formation memory, skip to result, castle states + Breach, boss rules, Crest, prep autosave; press-twice window, full remap and the hold time slider; the reading-time rule. Also in G3: the Bounty prep pennant, last night's units in the first shop, the elite rule ×2, the Final rush display, the Story help offer and the Held Strong badge. Then rerun D9 with the boss rules, D106 with castle states and Breach, tuning step 6, and D3 with the romance-day plan.
4. **G4 Extras, only after G3 passes D3, D22 and D94:** per-rank Castle Works toggles, partner lines on a rank buy, the cut-in's worried and smile faces, the One hand (right) and One hand (left) presets with their radial. Anything not done when 1.0 content is locked goes to the cut list.

### Look track (L)
Each step must pass before the next one starts.
1. **L1 Re-mock in HTML** (small): prep (clean run 1 version with tip 1 showing, and a stress version from the fixtures), Heraldry card template, sealed letter, talk scene and a talk scene after a reply, heart CG frame with the content-pack-off card, Units tab, fight result with bond gain, boss intro, relic pick + "Run saved", Midnight Bonus, Roll of Arms, loss run end, prep with a unit in hand. Only the real traits and numbers of this GDD. Each mock gets a grey-scale and a deutan copy and the **fresh-eyes check**: a person who never played an autobattler names everything on it in 10 s; 0 unnamed things on run 1 screens, max 2 elsewhere; each miss gets a word, a help line, or is cut. Style guide `docs/look/ui-style.md` matches §9a.
2. **L2 Gate 1: the 3-unit slice** (medium): clear and red moon field with the living wall, 3 heroine fight puppets + 1 enemy body (all through the locked house finish), outline shader, rings and bars, house banners, Heraldry HUD, poses + juice, one won and one lost fight ending on the result (why line, bond hearts, gate hit). Fixed seed, 20 s capture at ×1 and ×2. **Pass (Steam Deck and a TV at 2.5 m, one tester who never played an autobattler, one red-green colorblind tester or a deutan capture, also at 150% text and High contrast):** names the 3 heroines and says who is winning within 3 s; says which unit is 2★ within 3 s; says "the castle got hit" without reading; repeats the why line in their own words and names one prep change; buys and places a unit in 2 presses; the 3 heroines pass the silhouette lineup. Plus one full night end played through its beat order, and one full-board capture (8 vs 10) on the same plate: every unit's stars and bar stay readable, no plate covers another plate and every head is at least half visible. If it fails, the fix is outline, rim light and pose size, not more paintings. The TV test runs at 125% text. **Look-alike test:** 3 of 5 testers pick our screenshot out of 6 (5 from other autobattlers). If it fails, push the finish (more value banding, thicker ink), not more paintings.
3. **L3 Gate 2: Isolde's talk puppet + sealed letter** (medium). This is also the **art test**: Isolde is built to the full per-option budget (§7), plus 1 real adult-pack asset as a test (made outside this doc); then the checkpoint, style prefix, character LoRA settings and voice settings lock (the house finish, with the face and hair finish, and the style LoRA locked before L1, §9). **Pass:** on a TV at 2.5 m a tester names 6 of her 8 expressions (else face to 160 px); she idles, blinks and talks in Godot and on the Deck. If the puppet looks like a paper doll, fix it inside the puppet (more layer splits, arm and armour parts, stronger sway and head turn), never by switching to Live2D. The voice gate (§7) runs here.
4. **L4 All fight units** under the bible + lineup rules (big).
5. **L5 The other 7 talk puppets** (medium), then the **hub** (one painting + layers), then the **title**, then **heart CGs 3-5** (medium, then big).

**Romance cut order.** First, by default: the Heart 3-4 CGs of #6-#8 start as talk-puppet stills (staged like hearts 1-2) and are painted only after all 15 painted CGs of #1-#5 pass `lineup.py` face mode. If content runs long: (1) the Heart 3-4 CGs of #6-#8 stay talk-puppet stills; (2) the signature asks of #6-#8 (the 5 shared templates stay); (3) Hang Out text lines 4-6 of each set for #6-#8 (3 lines per set instead of 6; the data check then expects 3 Hang Out lines per set for #6-#8). Never cut a heart scene, a Heart 5 CG, voiced dawn or run-end lines, or the per-partner climb.

**Game cut order** (if G3 runs long): (1) the signature ask (the 5 templates stay); (2) Crest's "never rolls as a Night Effect" rule (Crest stays a relic; a Night Effect then never rolls for a trait that already has +1 from a relic); (3) hub props for Castle Works (the Roll of Arms row stays). Never cut the refund beat, ask templates (1) and (3), castle states + Breach, skip to result, formation memory or the per-partner climb.

### Content (after G3 and L2)
1. **M6 Romance, first 5 options.** Build: romance options #2–#5 to the budget (§7), all 5 hearts, all 10 partner perks in data before the D43 check, line sets and voices for all 5 and the enemy leader, bond rewards for the 12 normal units, romance options #6–#8 built as **normal units** (2 steps, 2 chats each) with a "Story coming soon" heart on their bar, the run-1 welcome chat, the enemy entrance beats and the Heart 4 worry passages, the full Gallery, content settings, B2 perks and partners. **Done when:** the D43 perk check and the D23 partner check run on the 5 options, and `tools/voice/check.py --unwritten` passes.
2. **M7 Content complete.** Build: the rest of the look track, UX polish, all launch content (20 units, 11 relics, 5 events), every setting, demo build. **Done when:** all launch content is in and the demo build is out.
3. **M6b Last 3 romance options.** Turn #6–#8 into romance options; their bond points carry over toward 100; their hearts unlock in order, max 1 scene per dawn, in the dawn order (§7); anything not played waits for the next dawn; their step chats stay. **Done when:** the same checks as M6 pass; the Heart 3 data check moves to the "all 8" rule.
4. **M8 Adult pack + release.** Build: the explicit content pack (art and scene text written outside Claude; scenes are text only, no new voiced lines), pack detection and the 18+ confirm, release builds and bug fixing. **Done when:** the release build is out.

**Cut for 1.0 (after launch):** Dawn Offer, Market, Scout, trait relics (Shield Oath, Quiver Wagon, Ley Line, Pitch Barrels; the first after-launch relic set), then Haggler, Royal Seal and Quartermaster, off-duty layer sets (8 ledger slots stay reserved), partner house rules (her perk 1 written as a house rule; only after the partner gate passes), the Spymaster perk, the 8 cut units (as a designed set later, with Rogue), the enemy leader's Heart 3 lines, per-rank Castle Works toggles if G4 runs out, difficulty levels 6-10, a screen reader for menus, Heraldry cards and letters (Godot AccessKit).

**After launch, maybe:** async PvP, items, other castles, chaos Night Effects, more than 8 Night Effects or 10 Midnight Bonuses, units other than the partner staying between nights, more romance options (9+), voiced chats and scenes, hand-made waves.

## 12. Decisions log

Every number is a starting number. A failed test changes the number, not the design.

**Test standard.**
- "Sim" = headless run sim with the §8c bots, on normal difficulty, B2, unless it says otherwise. The start level comes from the night (3/4/5/5); there is no "level 3 start" default.
- Hand-played logs are not grid data.
- **Paired seeds:** every comparison runs the same seeds with and without the change.
- **Sample size:** each sim test runs enough pairs that its 95% range is at most a third of its band width (2,000-32,000 pairs). A band too narrow for 32,000 pairs is widened. A test passes only if the 95% range is inside the band. Each band test names the one number it moves.
- Each test says what it counts: **fight points, night points or run points** (win-rate points per fight, per night or per run).
- **Forced-pick tests replace pick-rate tests** (D3, D16, D19, D43): the bot is forced to take each option, and the options are compared.
- **Bots compare, they don't predict.** Pick rates only come from human playtest logs.
- Every "about X" in a test is a band.
- **Single-night tests say their night.** Bond sims (D22, D53) use one fixed bond profile: all bond 0, the 20 as at run 2.

| # | Decision | Section | Test |
|---|---|---|---|
| D1 | A night is a mini autobattler of 6/7/7/8 fights; the army resets every night. | §3 | Playtest (input-log timestamps): the run's average night takes 6.5-9 min (new players up to 10); no single night over 10.5 min |
| D2 | PvE only for 1.0. | §3 | — |
| D3 | Days have no action limit. The day shop (2 tabs) sells everything for gold, with daily limits (1 level per building, 1 Hire, 2 Heal Castles, 2 Hang Outs); undo until Start Night (B undoes the last buy on a row first; a Hang Out that filled a step or heart can't be undone; undo gives back what that buy cost, and if one buy of the same kind is left that day, it drops to the 1st price and the difference comes back). | §5 | Playtest: a day takes ≤ 2 min (not counting scenes and chats). Sim (forced day plans, §5): smart day beats spend nothing by +4 to +10 run points; no fixed plan beats smart day; spend nothing at or below the median; romance day within −5 to 0 of the median; at Normal and Level 3, Castle Works off and full meta. Smart day buys Chapel on days 1-2 only and never a greyed row. If D3 fails on every sweep cell (day-4 cap off and on), the War Chest drops to ◉15, then Hire to 3 × cost + 1 |
| D5 | Run = 4 nights / 28 fights, about 40 min. | §3 | Playtest over 5 runs: 35–45 min (first run ≤ 50) |
| D8 | Castle health 40 (your life bar; +5 per Walls rank). Lost fight = night base + threat; big fight = 2 × night base + threat. | §3 | Sim (Castle Works off): B2 loses 3–7 fights per run; B2 wins 45–55% of runs (D94); B0 wins < 10% |
| D9 | `Budget(N, f) = (8f − 4 + 6(N − 1)f) × night tune` (0.50 / 1.20 / 1.18 / 1.08), elite ×1; boss = 40% of the final budget + `sqrt(share / 5) × boss_power_pm`; max enemies = planned level + 2 (planned level = the night's base start level + floor((f − 1) / 2)); 3 bosses, each with one signature rule. | §3, §4 | Sim: B2 wins 75–85% of fights (fights 1–2: 90%+) and 60–70% of bosses. Budget order: table number → + partner (3 at 1★, 9 at 2★) → × Bounty, difficulty and Assist. If fights 1–2 miss 90%, lower the night-1 number, not the add-ons. Close-fight band (§8c step 2) |
| D10 | Shop odds table; the shop sells your 20 units except your partner (19); a short tier's odds shrink by its share. | §4 | Sim: a chosen 3-cost hits 2★ by fight 5 in ≥ 60% of nights (night 2); a chosen 4-cost (night 3): level 5 start, 7 fights, 30 gold: 2★ 4-cost in 50–75% |
| D11 | Level = start + floor((f−1)/2) + bonus levels, max 8. Level Up (from run 2): 2 × current level (Tactician half); max 1 a prep on runs 2-3, max 2 from run 4. | §3, §4 | Unit test. Sim (forced, paired): forced fast-level bot vs forced reroll bot within 5 night points. Use rates only from human logs |
| D12 | Night pay 8 (11 / 14 with Treasury, +1 per Tithe rank), +5 after every fight, +2 per win; bench sells for what you paid at night end; gold stays between day and night (War Chest, D95). | §3 | Sim (gold log, no Treasury; start gold and perk gold counted separately): night 1 48–60 gold in, night 4 62–78. Playtest log: players spend 35–45 on units on night 1 |
| D13 | Copies 11/15/12/10/9 per unit, refilled each night. | §4 | Sim: an all-in reroll bot (night 1: level 3, 6 fights) gets a 3★ 1-cost in 40–65% of nights and spends 30+ gold doing it. 3★ 3-cost ≤ 35% of all-in nights at start level 7 (night 4); if over, 3-cost copies 12 → 10. Runs once for a partner of each cost 1–5. If only one partner cost fails, fix the odds rule first, not the copies |
| D14 | Unit stats; health ×1.8 and attack ×1.5 per star. | §4 | Sim (paired): 2★ 1-cost board vs 1★ 3-cost board wins 45–55% |
| D15 | 8 traits and their tiers. | §4 | Sim: no trait at its 2nd step or higher in > 40% of winning boards |
| D15b | Comp spread | §4 | Sim (B2 winning boards, Normal, no Night Effect; a comp = the 2 active traits with the most units on the field, ties: lowest trait id): no comp over 25% of winning boards; at least 4 comps at 8%+. If it fails, move the top comp's trait step numbers first, then shop copies |
| D16 | Relics instead of items: pick 1 of 3 after nights 1–3 (1 of 2 from the 4 simplest on run 1; 4 with Collector); 11 for 1.0 (run-1 relics: Battle Standard, Rank and File, Mana Crystals, Old Bell; relics 5-11 bought with Unlock Points); *buy* relics: Hiring Sergeant, Fletchers' Guild, Crest; from run 2 each offer is built in order: (1) 1 *buy* relic that can show, if any; (2) the rest from open relics that can show and that you have not passed this run, at most 1 of relics 1-4 while 2 or more unheld relics 5-11 are open; (3) if still short, relics 1-4, then relics passed this run; held relics never show again in a run; if fewer relics can show than the offer size, the offer shows all that can; if none can show, the pick gives +◉5 instead; the Bounty pick is built after the normal pick, and the normal pick's relics count as passed. | §4, §6 | Sim (forced): B2 forced to take each relic after night 1; every relic is within ±5 run points of the median relic. Unit test: every offer from run 2 shows min(offer size, relics that can show) choices, on the run-2 profile with 0 and 1 bought relics, also with Collector and with a Bounty win on nights 1-2 |
| D17 | CombatSim per §8a, 20 ticks/s, whole numbers only, own PCG32. | §8 | Test: same seed → same event-log hash on Windows and Linux; PCG32 locked-output test |
| D18 | Tests: GUT, property tests, replay tests. | §8 | CI fails if `TESTS_RUN` is lower than expected |
| D19 | Buildings: Treasury ◉8 / ◉9 (pay 8 → 11 → 14), Barracks ◉18 / ◉28, Chapel ◉10 (1 level, +5 every dawn, never above max). Total ◉73. | §5 | Forced buy (paired; 1 castle health = 1 gold): Treasury and Chapel bought on day 1 pay back ≥ 1.3× by run end, on day 3 ≤ 1.0×; Treasury L2 bought on day 2 pays back ≥ 1.0× (runs 2+ profiles); each Barracks level within 5 run points per 10 gold of Treasury level 1 bought on day 1. Price sweep in §8c step 5 |
| D20 | Heal Castle: +6 health for ◉5 (2nd in a day ◉8); while Breached the first Heal is ◉3 for +8. Chapel: +5 every dawn, never above max, 1 level. | §3, §5 | Sim: the healing B2 actually gets is 30–50% of max health per run |
| D21 | Events from run 3: 50% on days 2-4 in runs 3-4, every day 2-4 from run 5; 5 events, 1 of them a partner event (A Quiet Word; free). | §5 | Travelling Merchant in the D3 sweep. Event gold counts in D12; D3 and D33 re-run with run-5 events on |
| D22 | Bond: +1 per fight won with the unit on the field; partner +2 on runs 1-2, +1 from run 3; her ask +5 (max 4 a run); Hang Out +6; A Quiet Word +5; **max 40 per unit per run from all sources**; Heart 3 challenge = win any fight with her + 3 other units of her Heart 3 trait (counted at fight start), counts after Heart 2 and saves, 1-run backup; Heart 5: 100 points + one won run with her as partner after Heart 4. | §7 | B2-bond doing asks vs ignoring them ≤ 5 run points apart; each ask template's done rate 30-80%; winning runs with 3+ asks done hit 40 bond in ≥ 85%; runs with no asks and no Hang Out hit 40 in ≤ 15%; B2-bond doing asks, losing on night 2, still reaches Heart 1 in ≥ 90%. Sim (B2-bond as partner): passes the Heart 3 challenge within 1 run in ≥ 70% of runs that reach 60 points. Unit test: the Heart 5 check |
| D23 | Partner: 1 romance option, picked per run; the only unit that stays; always 3-cost stats; 1★ before her `partner_2star_night`, 2★ from it (default night 3; one night earlier with Sworn Shield); not in the shop that run; partner levers: health (800-1400), then attack (900-1150), then 2★ night (2-4). | §7 | Forced-partner sims, 2,000 runs each: every partner within ±5 run points of the median partner on the run-3 profile and ±8 on the run-1 and full-meta profiles; partner gate 40-62% with Castle Works off on Normal and 10-35% on Level 5 with full meta. Sworn Shield adds ≤ 8 night points on the night it moves |
| D24 | Unlock Points formula (no gold bonus; floor 15 on your first 3 runs; difficulty bonus; Assist ×1.0); they buy Castle Works, relics 5-11 and 4 perks (645 in total); romance options, hearts and scenes never cost points. | §6 | Sim (B2, Normal): median 38-50 points per run; full wins 55–65; night-2 losses about 15 on runs 1-3 (the floor), 10–14 from run 4; the tree fills around run 15 (±20%). From run 4, a bot that throws after its 4th win earns no more points per minute than B2 (the run-4 profile has no floor) |
| D25 | Fun is tested by hand on a Deck with a controller before more content (G2 human gate); bots and sims compare, they never replace it. | §11 | G2 pass |
| D26 | Every unit is an adult; romance options are 21+; the player is the castle's adult lord. | §7 | Data check: every shipped romance option has a stated age ≥ 21. Art review (D59) |
| D33 | One gold for day and night; it carries over (War Chest cap into a night); no conversion. Start of run ◉20. Gold left at run end gives nothing. | §3, §5 | Sim (Castle Works off and full meta): median coffers at Start Night ≤ ◉10; median gold lost at run end (unspent when the last fight starts) ≤ ◉5; per night, the top 10% of gold spent is ≤ 1.5 × that night's median, also with Bounty always on; with the day-4 cap as chosen by the §8c step 5 sweep |
| D34 | Base start level by night 3/4/5/5; Barracks +1 per level; every start-level cap is 7; night pay 8 / 11 / 14. | §3, §5 | Sim: worst → best start setup adds 15–25 night points, never > 30 |
| D35 | Night Effects: random at dawn (none on night 1); every one is "+1 [trait] tonight"; only for traits with 4+ units in your 20, never the Crest trait; each trait buffed by exactly 1; enemy types rolled separately; the card shows "next bonus" jumps. If Cleric or Flame tests under the band, its effect also gives a free copy of the cheapest unit of that trait. | §4 | Sim grid: buffed trait +5 to +15 night points; no trait is best under > 3 of the Night Effects. Data check: every partner has 5+ traits that can roll |
| D36 | Midnight Bonus: 1 random of 10 after fight ceil(F/2); always does something for your board; worth 5–7 gold. | §4 | Sim (paired, forced bonus from the middle of night 2): best and worst bonus differ by ≤ 5 run points. Unit test: "+1 level now" only rolls at level 5 or lower |
| D37 | Final boss can be retried until you win or the castle falls; new seed, +10 gold per retry. | §3 | Sim: ≤ 10% of lost runs are lost on one fight that took ≥ 50% of the castle's starting health. Unit test: a retry gives +10 gold and a new seed |
| D39 | Hang Out with a non-partner gives that unit +2 shop copies tonight. | §4, §5 | Sim (paired): one non-partner Hang Out adds +2 to +5 night points; raise to +3 copies only if under 2 |
| D40 | Hire (from run 2): a 1-2 cost unit at 2★ on tonight's bench, ◉3 × cost + 2, max 1 a day; uses 3 shop copies; sells for 3 × cost. | §5 | Sim (forced, paired): one Hire adds 4–8 night points (nights 2–4 grid states); a Hire plan within 5 run points of the median plan; a "hire and sell" bot never beats B2. Playtest log: players hire on 30–60% of days |
| D41 | Rested (partner Hang Out, or free while Breached): +20 starting mana every fight tonight, same for every partner. | §5, §7 | Sim (paired): Rested is worth 3–6 night points |
| D42 | One stacking rule: from non-units, a trait gets max +1 count per night (the first one works, the other shows "Already +1 tonight") and limited % bonuses on one stat add up to max +30% (the extra is cut); Rested, buildings, Castle Works and difficulty are never limited. | §4 | Unit test over all data combinations |
| D43 | Partner perks: 2 per romance option (hearts 2 and 4), pick 1 at dawn on day 3. 0 perks: no pick; 1: applies on its own; 2: pick 1. | §7 | Sim (forced): B2 forced into each perk; best and worst differ by ≤ 6 run points |
| D44 | Difficulty 1-5 (1 budget ×1.1, ×1.15 nights 2-3; 2 castle −15 and Heal ◉7 / ◉10; 3 Reroll ◉3; 4 budget ×1.12, multiplied with Level 1's (×1.23; ×1.29 on nights 2-3), and Malgrave adds the other night-2 boss rule; 5 no final retry and enemy health +5%), opened per partner; Assist instead of an easy mode; hearts and scenes never need difficulty. | §6 | Sim on the full-meta profile (Level 4's ×1.12 swept multiplied with Level 1's): each level costs 8-12 run points from the one below; Level 5 at 20-30%; both must pass; every partner 10-35% at Level 5 |
| D45 | New this run: run 1 the base game (relics 1 of 2); run 2 Hire + Level Up (and Lirael, Thalia); run 3 events + her asks; run 4 Bounty + starting perks (Level Up max 2 is a limit on the pennant); max 2 new per run on a "New this run" card; Veteran start turns all on and has a day 1; run 1 is the tutorial run and starts at night 1 prep. | §6 | Playtest: 2 of 3 new testers finish night 1 alone. CI: 100 B1 runs per run 1–4 setup, no crash. One locked replay test of run 1 night 1 per shipped romance option |
| D46 | No time limits: §11 is an ordered build list with "done when" checks, a cut list and an after-launch list. | §11 | Each step's check |
| D47 | Enemy types have no target rules, one rule each: Raiders fast, hit hard early (+20% attack speed, +20% attack damage for the first 5 s; can't roll with an Archer buff), Engineers slow, armored (+20 armor, −10% attack speed; no counter in 1.0, Rogue after launch), Ambushers jump to your lowest-id ranged unit at fight start (Archer, Mage), Shieldwall resists magic (20% less ability damage; Mage, Order of the Flame). | §4 | Sim (paired): each enemy type lowers the win rate of the traits it counters (its `counter_tags`) by 5–15 night points vs the no-type baseline |
| D48 | Trait count: different units only, checked once at fight start after the stacking rule; the "who counts" table in §4 is the only list of what counts. | §4, §7 | Unit test for every cell of the "who counts" table |
| D49 | Start level capped at 7 after all sources; options that would do nothing are not offered. | §3, §5 | Unit test |
| D50 | Settings screen (§10); look-and-feel only, saved apart from game saves; adult content off by default and only with the content pack. | §10 | Unit test: a fixed list of settings combos (each setting at its min and max, the others default) replays a saved input log exactly. Static check: nothing in `combat/` or `night/` reads Settings. Deck playtest: every setting reachable with a controller |
| D51 | Starting perks worth about ◉9-15: Full Coffers and Fortified free; Veteran, Tactician, Master Builder, Collector at 25 points each; Sworn Shield earned at Heart 5; from run 4. | §6 | Sim (forced, paired): each perk within 5 run points of Full Coffers |
| D52 | Simple names everywhere (see Glossary). The Glossary says which words players see. | all | String-table lint (D75) |
| D53 | Every unit has a bond bar: normal units 20 points, 2 steps (chat + close-up crop, chat + veteran colors); romance options 100 points (5 hearts, each with a chat and a scene). A chat at every step and heart. | §7 | Sim (paired, fixed bond profile): B2-bond loses ≤ 5 run points vs B2. Data check: every normal unit has exactly 2 chats and 2 veteran color presets. Playtest: 2 of 3 testers keep a unit on the field to fill its bar at least once |
| D54 | 8 romance options, all designed (§7), all in the 18 starter units; built in 2 batches: 5 in M6 (plus #6–#8 as normal units), and #6–#8 become romance options in M6b, after M7. Heart 3 traits: for 5, no trait more than 1; for 8, each starter trait 1–2. | §7, §11 | Data check. Sim: D23 on the shipped set |
| D55 | Hang Out: any unit in your Company, +6 bond, ◉3 (2nd in a day ◉5), max 2 per day; on a full bar it still gives Rested or +2 copies; a Hang Out that fills a step or heart can't be undone. | §5 | Playtest log: 50%+ of players Hang Out on most days |
| D56 | Voice: partner short lines and the enemy leader's boss lines are voiced (local Qwen3-TTS, designed voices, never cloned); 24 lines per option (cap 24); chats and scenes are text with the talk puppet; subtitles always on; Voice slider; one batch script from the string table; writing locked before voicing. | §7, §9, §10 | Data check: every shipped option ≤ 24 voiced lines, each ≤ 12 words. L3 voice gate (§7). `tools/voice/check.py --unwritten` passes before M6 ends. Playtest: 2 of 3 testers say the partner "felt present" |
| D57 | The day hub is one painted panorama with layers per building level and per Castle Works rank. | §9 | All levels share one canvas and anchor; no visible jump between levels (contact-sheet review) |
| D58 | The field has 2 painted bases (clear night, red moon); weather and Night Effects are particles and a color grade. | §9, §9a | Gate 1 |
| D59 | Every shipped image passes the 6-question review; `check_art.py` gates the build. | §9 | Zero unreviewed images in any build |
| D61 | Armor = `damage × 100 / (100 + armor)` rounded down; run 1 night 1 is always Shieldwall. | §4, §8a | Unit test (armor table); data check on the run-1 seed |
| D62 | Bounty: from run 4, off by default, a prep pennant before the big fights of nights 1-3; budget ×1.35; win +◉8 and 1 of 2 extra relics; loss +3 castle damage; out of the main grid. | §3 | Sim (paired, Bounty always on vs never): run win rate −8 to 0 run points; gold and relic gain positive. B2 that turns Bounty on only at castle health ≥ 25 gains +1 to +6 run points vs never |
| D63 | Bench units sell for what you paid at night end; field units leave for 0; a Hired 2★ sells for 3 × cost; free and Refugee units sell for 0; a combined unit sells for the gold paid for its bought copies. | §3, §4 | Property test: the night-end refund equals the gold paid for those bench units; prep never creates gold |
| D64 | Max 1 heart scene auto-plays per dawn and on the run-end screen; step chats wait as sealed letters; the run-1 welcome chat plays outside the max; hearts with no next dawn (night 4, day 4, lost run) play on the run-end screen in the same order; a normal unit's step chat from a Hang Out plays right away; a heart filled in the day plays its chat and scene together at the next dawn ("♥2 reached! Plays at dawn."); dawn order: (1) the partner's oldest waiting heart (chat + scene), then stop; (2) else another romance option's waiting heart (lowest id), then stop; (3) else step chats wait as letters; a heart's chat never plays without its scene; anything not played waits for the next dawn (Gallery "new"; dawn card "New in the Gallery: <name> ♥1"). | §7 | Unit test: never more than the max per dawn or run end; the order holds; the welcome chat's place in the dawn order. Save/load test for a heart earned on night 4, on day 4 and in a lost run |
| D65 | Partner lines in 3 sets by heart level (dawn 3, end-of-night 2, Hang Out 6 per set) + 1 "we lost a fight" line (`fight_lost`); normal Hang Out lines from a class pool (5 × 2); scenes 250 (Hearts 1-2) and 450 (Hearts 3-5), normal chats 40, partner lines ≤ 12. | §7 | Data check: every shipped option has every line in all 3 sets. Unit test: no line repeats until every line of that kind in her set has played (1,000 sim runs). Word counts: data warning at ±20% |
| D66 | Partner pick screen (portrait, traits, role words, 12-word pitch, "Next: Heart X — what is needed", only built options); the player is the unnamed castle lord ("my lord"). | §7 | Data check: every shipped option has role words, a pitch ≤ 12 words and a stated age. Review: no two options share a personality type |
| D67 | Art test = look step L3: Isolde built to the full per-option budget, plus 1 real adult-pack asset as a test; the house finish (with the face and hair finish) and the style LoRA lock before L1 re-mock art; checkpoint, style prefix, character LoRA and voice settings lock after it. | §9, §11 | Isolde has everything in the per-option budget (§7) and passes the art hand review and gate 2 |
| D68 | Sim speed gate and test hooks: own PCG32, ids by hex index, `floor_div`, action log with timestamps, data-version hash, `TestOverrides` never in a normal build. | §8 | 10 fights/s/core and full grid ≤ 12 h on 8 cores. Per-commit smoke sim ≤ 15 min; big batch ≤ 48 h. CI: locked-output test, `TESTS_RUN` check, no `TestOverrides` in a release build |
| D69 | B2-bond bot; B2 plays the full run (night, day plans, relics, perks, partners, asks). | §8c | Runs in CI |
| D70 | Hand testers: most have never played an autobattler (G2: 3 of 5). | §11 | Tester list check. G2: 4 of 5 can say what one day buy did that night |
| D71 | One fixed button map (§4); Start = pause; hold R2 = Start Fight / Start Night / skip; the help line is the legend in runs 1–3. | §4 | Input-log press counter (a press-twice counts as 1 press, in prep and the day): every prep action ≤ 2 button presses. Deck playtest: every action reachable. Input-log check: from the dawn fade to the hub, at most 4 presses on any day if you open no letters (the dawn card needs no press; a heart scene counts 2, skip and reply (press-twice mode counts each press-twice as 1); the perk pick 1, an event 1; the run-1 welcome chat counts as an opened letter) |
| D72 | Readability: body text 20 px, decision text in prep 20 px, min 16 px (names and flavor) at 1280×800; no UI scale setting (the canvas scales to window height); text size 100/125/150% grows reflowing panels only; line display times by formula; auto-pause. | §10 | CI test of every text size at 1280×800: no cut or overlapping text, nothing under its minimum; golden PNGs at 1280×800 after art lock |
| D73 | Day shop in 2 tabs with "Tonight:" lines; the dawn card (3 rows) pinned with last night's result; Start Night shows the War Chest line. | §5 | Data check: every "Tonight:" line ≤ 60 characters. G2 check |
| D74 | "Run saved. Good place to stop." after each relic pick; ×2 default from run 2; previews always on. | §3, §4 | Unit test: quitting at "Run saved" and loading gives the same day shop |
| D75 | String-table lint: banned words never shown (§8 list) and Glossary synonyms fail. | §8 | Build fails on any banned word or synonym (whole words only) in a player-facing string |
| D76 | "Shop chance" panel and odds strip in game; the help line shows "next bonus" jumps. | §4 | "Shop chance" numbers match a 100,000-roll script within 1 point; the first shop of nights 2-4 checks only the slots not replaced by last night's units |
| D77 | Gold log per source (incl. start, perk, retry and event gold; bench refunds and sells are negative "Spent at night"); gold in/out behind "More" on run end, the split there too. | §3 | Unit test over 1,000 sim runs: start gold + gold in − gold spent = gold now |
| D79 | Fights are plain TFT like in League: your side 7 × 4, bench 9, 1 unit per hex, no castle pieces on the board; units walk to and attack the nearest enemy; a fight ends when one side has no units left, time limit = loss. Castle health is your life bar; lost fight = night base + threat; big fight = 2 × night base + threat; min 1. | §3, §4, §8a | Sim: D8 bands hold. Replay test: same moves on Windows and Linux |
| D80 | No build goes to Jorn until it has the painted field with the gate-1 fight units and wall, the Heraldry UI, and the tutorial run. | §11 | Gate 1 passes; a new player finishes run 1 night 1 without help |
| D82 | UI style is Heraldry (picked by Jorn over Ink ledger and Night signal). | §9a | Three-second test on 5 mocks; grey-scale check |
| D83 | Painted 2D field (wall bottom, forest top), 2D puppet units (pose + puppet + juice), painted hub. No 3D unit models (Jorn). | §9 | Gate 1 |
| D84 | Talk scenes: Godot layered puppet for all 8 heroines, no Live2D (Jorn: no rigging). Mouth from the voice's sounds (Rhubarb, 7 small mouths). | §9 | Gate 2 |
| D85 | Prep layout: bench always visible on the wall walk, trait column left, odds strip, purse rule, preview before press, buy and place in 2 presses. | §4, §9a | Focus map test; press counter |
| D86 | Color rules: gold = money + focus stitch only; tier 5 = ermine; no trait or house on gold or system red; hatching on; allowed text pairs; one seal per screen; plain digits. | §9a | UI lints in CI |
| D87 | Why line + Tally after every fight; "Lost because" on run end. | §4 | One sim fixture per rule |
| D88 | Living wall with house banners, damage overlays by castle state and the lost-fight gate hit (presentation only). | §4, §9 | Gate 1 |
| D89 | Text: body 20 px, floor 16 px; no UI scale setting; bars by lightness and shape (linen ally / red enemy). | §10 | UI tests |
| D90 | Sealed letters for step chats; talk puppet face ≥130 px; Log/Auto/Skip; 4 talk backgrounds; partner in the hub as Hang Out. | §9, §9a | Gate 2 |
| D91 | Run end is the partner's screen with a run badge; Gallery trophy room; Roll of Arms; run track. | §9a | Fresh-eyes check |
| D92 | House finish + unit bible + lineup check + art ledger. Relics, bonuses and marks are SVG charges. | §9 | `check_palette.py`, `lineup.py` |
| D93 | Two build tracks: game (G1-G4) and look with gates (L1 re-mock → L2 slice → L3 talk puppet → L4 units → L5 hub/title/CGs). | §11 | Each gate's pass test |
| D94 | Same 20 units every run (18 starters + Lirael Thornwood, Thalia Mossvale; Jorn); 8 written units off for 1.0; no unit unlocks; Unlock Points buy Castle Works (Walls, Reserve, Tithe, Drill Yard), relics and perks; levels tuned on full meta. | §2, §4, §6 | 20-unit test 45-55% (Castle Works off); price-by-power ≥ 0.4 run points per 10 points; full meta ≈ 75-85%; partner gate |
| D95 | War Chest: carry max ◉25 into a night on days 1-3 (day 4 has no cap while D3 and D33 pass), the rest waits at home; Market and Scout cut. | §3, §5 | D3, D33 |
| D96 | Day prices: Barracks ◉18 / ◉28, Heal ◉5 / ◉8, Treasury ◉8 / ◉9, Hire = 2★ of a 1-2-cost at 3 × cost + 2 (sells for 3 × cost). | §5 | D3, D40, price sweep |
| D97 | Night Effects are all "+1 [trait] tonight" (no nerfs); Level 4 = enemy budget ×1.12, multiplied with Level 1's. | §4, §6 | D35, D44 |
| D98 | Priced Level Up (2 × level; max 1 a prep runs 2-3, max 2 from run 4). | §4 | D11 |
| D99 | Her ask (from run 3; partner win bond +1 then), signature ask, Hang Out +2 copies, her cut-in, her advice, reacting dawn lines, refund beat (the signature shot: 1.5 s first in a run, then half; A skips). The hook line: "Your army is gone at dawn. She stays." | §3, §7 | D22 |
| D100 | Partner levers (health, then attack, then 2★ night); D23 = ±5 (run 3), ±8 (run 1, full meta); partner gate. | §7 | Forced-partner sims |
| D101 | Assist (Story and Story+ presets, ×1.0 points) instead of an easy mode; per-partner climb with "Best win" marks. | §6 | Story ≥ 75% (run 1), < 97% with full meta; B1 with Story+ ≥ 95% (run 1); enemy 85% alone 55-65% |
| D102 | Castle states by % of max (Strong 75%+, Damaged, Breached ≤ 37%) + Breach help. | §3, §5 | Breach +2 to +6 run points; D37 ≤ 10%; no throw bot beats B2 |
| D103 | Boss signature rules; Crest; a *buy* relic in every offer from run 2 when one can show, and the no-repeat offer rule. | §4 | D9 60-70% |
| D104 | Formation memory, skip to result, run 1 = tutorial run, new-this-run plan, Where the castle fell, prep autosave. | §4, §6 | Cursor path ≤ 15 steps; replay hash |
| D105 | Veteran colors; cut list; system freeze; human gate; one source of truth; tuning order. | §2, §8c, §11 | CI + gates |
| D106 | Castle pressure: night base 1 / 2 / 3 / 4 *(sweep)*; big fight 2 × night base + threat; gate forecast "big fight up to −X". | §3, §8c | Sim (B2, Normal, run-3 profile, Castle Works off): median castle at day-3 dawn 55-80% of max, at day-4 dawn 35-65%; at least 25% of runs are Damaged or Breached at some dawn before day 4; on full meta 30%+ of lost fights are on nights 2-3 |

**Risks**
- **28 waves per run:** generated, never hand-made.
- **Balance:** only possible with the sim. The sim speed gate (§8c) guards the grid; if it fails, port CombatSim or shrink the grid.
- **Rebuild fatigue** (building an army 4 times): helped by Night Effects, enemy types, Hire, the partner and her ask, relics, Midnight Bonuses, formation memory, skip to result, last night's units in the first shop of nights 2-4 and the higher start levels on later nights. G2 asks about it directly.
- **Same 20 units every run could feel samey after many runs:** Night Effects, enemy types, relics, the partner, the per-partner climb and Castle Works carry the variety. G2 and later playtests log a 3rd-run rate; the 8 cut units are the first content after launch.
- **Power creep from Castle Works:** capped by the 645-point tree, the full-meta profile for every difficulty target, and the "Castle Works: Off" toggle.
- **Time creep:** soft timers, ×2 speed, skip to result, fight time limits, shorter prep timers and ×2 default if nights run long, "Run saved" stop points.
- **Too much content:** a fixed budget per romance option and per normal unit, the art ledger and voice ledger caps, the system freeze and the cut list (§11).
- **8 romance options = most of the art and writing:** 5 in M6, the last 3 built as normal units in M6 and made romance options in M6b after M7, and the art test (L3) builds Isolde fully first, and the romance cut order (§11).
- **Puppet look:** if the talk puppet looks like a paper doll, fix it inside the puppet: split arms and armour into more parts, stronger sway and head turn (gate 2). No Live2D.
- **Voice:** every partner line is text plus a voice file plus a mouth check. The 24-line cap and the batch script keep it small.
- **Bond bars could push players to play units they like over units that win.** That is fine as long as it stays a choice: no bond reward adds power, except partner perks and Sworn Shield.
- **One gold balance:** saving can snowball (strong night → more gold → stronger day; Bounty adds to this); the War Chest caps what goes into a night. Each has a test (D33, D3, D22, D62).

## Glossary

"Shown" = does the player see this word in the game. Words marked "no" are banned from player-facing text (D75) or are only for this doc. "Same thing" lists words the string lint fails, so one thing always has one name.

| Word | Shown | Same thing (lint fails) | What it is |
|---|---|---|---|
| Gold | yes | Crowns, coins | The one currency, used in the day and at night. Always shown with the coin ◉ |
| Castle (castle health) | yes | HP, life, keep health | Your life bar, like TFT player health; lost fights lower it |
| Strong / Damaged / Breached | yes | — | Castle states by % of max castle health (§3) |
| Breach | yes | — | While Breached: a cheap first Heal and a free Rested partner |
| War Chest | yes | — | At most ◉25 goes into a night on days 1-3 (day 4 as the §8c step 5 sweep picks); the rest stays home until dawn |
| The Company | yes | roster, Muster | Your 20 units. The same every run |
| Night Effect | yes | Omen | Tonight's random "+1 [trait]" |
| Midnight Bonus | yes | Twist | Random free bonus in the middle of a night |
| Relic | yes | Trophy, item | A rule you pick after a night that lasts the whole run |
| Crest | yes | — | Relic: +1 to one trait every night; that trait never rolls as a Night Effect |
| Partner | yes | Companion | The romance option you pick for a run; stays every night |
| Partner perk | yes | Vow | A side-grade for your partner, picked on day 3 |
| Her ask | yes | quest, task | A small goal from your partner each night, +5 bond |
| Rested | yes | Boon | Partner Hang Out or Breach: +20 starting mana tonight |
| Hang Out | yes | Spend time | Day shop item: +6 bond with one unit (+2 shop copies tonight for non-partners) |
| Bond | yes | Affection | Points that fill a unit's bar |
| Full for this run | yes | — | A unit hit 40 bond this run; Hang Out says "No bond today" |
| Bar full | yes | — | A bar is completely full (20/20 or 100/100; #6–#8 before M6b only at 100/100) |
| Story coming soon | yes | — | Bar text for #6–#8 before M6b: "x/100 · Story coming soon" |
| Step | yes | — | One of the 2 parts of a normal unit's bar (10 points each) |
| Heart | yes | — | One of the 5 parts of a romance option's bar (20 points each) |
| Chat / letter | yes | — | A short text talk at each step or heart; pick 1 of 2 replies. Step chats arrive as sealed letters |
| Scene | yes | — | A romance option's heart scene (Hearts 1-2 about 250 words, 3-5 about 450), replayable in the Gallery |
| Heart 3 trait | yes | — | The trait a romance option needs for her Heart 3 challenge |
| Heart 3 challenge | yes | Loyalty condition | Win any fight with her and 3 other units of her Heart 3 trait |
| Veteran colors | yes | outfit | A normal unit's step 2 reward: a new color set |
| Hire | yes | Recruit | Day shop item: a 2★ 1-2 cost unit waits on tonight's bench |
| Level Up | yes | Rally | Pay 2 × your level for +1 level now |
| Heal Castle | yes | Mend, repair | Day shop item: +6 castle health |
| Enemy type | yes | Faction | Tonight's enemy army and its one rule |
| Big fight (elite or boss) | yes | Assault | The last fight of a night |
| Elite | yes | — | An enemy one star above its budget, with the "!" pennant and its type's rule ×2 |
| Bounty | yes | — | Optional harder big fight (nights 1-3), switched on by its prep pennant, for +◉8 and an extra relic pick |
| Next bonus | yes | tier, breakpoint | How players see a trait step: "+1 Knight: 3 → 4 = next bonus!" |
| Already +1 tonight | yes | capped | Greyed tag on a second +1 to the same trait |
| Max +30% tonight | yes | capped | Greyed tag on a stat bonus past the buff limit |
| Shop chance | yes | odds panel | Panel from the level block: shop odds and copies left |
| Help line | yes | tooltip | One sentence about the focused thing, with its buttons |
| Why line | yes | — | One line after each fight that says why you won or lost |
| Final rush | yes | — | From 25 s into a fight every hit deals +50% |
| Tally | yes | stats, damage meter | Per-unit sheet after a fight |
| New this run | yes | — | Card at run start with up to 2 newly turned-on things |
| Run saved | yes | — | Stop point after each night's relic pick |
| Quit to Menu | yes | — | Leaves the game; the run stays saved at the same prep |
| Give up run | yes | abandon, forfeit | Ends the run as a loss with no Unlock Points floor |
| Tonight: line | yes | — | One line per day-shop row saying what the buy does tonight |
| Gold log | yes (as Gold in / Spent at night / Spent in the day) | — | Every gold change with its source |
| Bench sold | yes | — | Night-end refund for units on your bench |
| Unlock Points | yes (with a key icon) | UP, Renown | What you earn per run to buy Castle Works, relics and perks |
| Castle Works | yes | upgrades | What Unlock Points buy for the castle: Walls, Reserve, Tithe, Drill Yard |
| Roll of Arms | yes | Unlocks | The page where you spend Unlock Points |
| Treasury / Barracks / Chapel | yes | — | The 3 buildings bought with gold in the day |
| Assist | yes | Easy | Optional help: more castle, weaker enemies, retry a night (Story and Story+ presets) |
| Difficulty 1–5 | yes | Siege Levels | Harder levels, opened per partner (§6) |
| Best win | yes | — | The highest level you beat with a partner; a charge on her banner |
| Bare | yes | — | Mark on a win with Castle Works off |
| Collector | yes | — | Starting perk: relic picks show 4 choices |
| Dodge | yes | Evasion | Elven main stat |
| Field | yes | board | Where your units fight (the hex board) |
| Reach | yes | range | How many hexes away a unit can attack |
| Day shop / Start Night | yes | Day ledger, End day | Where you spend gold in the day |
| Tier | no | — | Doc word for a trait step; players see "next bonus" |
| Trait count | no | — | Doc word for how many different units have a trait |
| Buff limit / stacking rule | no | — | Max +1 trait count and +30% per stat from non-units |
| Who counts | no | — | The §4 table of what counts for traits, challenge, limit, bond and budget |
| Threat | no | — | Doc word for how much a live enemy adds to castle damage; players see "If you lose: up to −X" |
| Planned level | no | — | Doc word for the level used for max enemies |
| Night base | no | — | Doc word for the per-night part of castle damage (1 / 2 / 3 / 4) |
| Full meta | no | — | Sim profile with all Castle Works, the best perk and relics 5-11 |
| RunFeatures | no | — | Data resource for which systems are on in each run |
