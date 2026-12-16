# M3 part 1: the day and the full run

A run is now 4 nights with a day before each night (GDD §3, §5). You buy castle buildings and units in the
day, and the run carries your gold, castle health, buildings and bond from night to night.

![Day shop, Castle tab](img/06_castle_tab.png)

## How to play it

Start menu → pick your **Partner** → **New run**. On your first run there is no day 1: night 1 starts at once.
After each night: "Run saved. Good place to stop." → **Next Day** (A) or **Quit to Menu** (B).
**Continue the run** on the start menu brings you back to the day shop or the next prep.
**Veteran start** turns on everything that normally opens on runs 2–4 (Level Up, events, Night Effect nerfs).

A day goes: **Dawn** (your partner's dawn line, Chapel healing, last night's damage) → an **event** (from run 3)
→ the **day shop** → hold R2 for **Start Night** ("Carry 32g → tonight +13 pay").

| Day shop | Controller | Keyboard | Mouse |
|---|---|---|---|
| Pick a row | D-pad | Arrows | hover |
| Castle tab / Units tab | L1 / R1 | Q / E | click the tab |
| Buy the row (Units tab: Hire) | A | Space | click the row or Hire |
| Hang Out | Y | F | Hang Out button |
| Undo the last buy on the row | B | Backspace | right click or Undo |
| Units: Tonight / All filter | X | R | click the filter |
| Start Night | hold R2 | hold C | Start Night button |

![Units tab](img/07_units_tab.png)

## What is in

| GDD | Built |
|---|---|
| §3 run | 4 nights, castle health / gold / buildings / used Night Effects and Midnight Bonuses carry over. Night pay +8 at the start of every night (Treasury 13 / 18). Run end screen (nights survived, gold in/out, partner bond, top bond gains). |
| §5 day | Dawn, the dawn card pinned on the right, the 6 events, the day shop in 2 tabs with daily limits and undo, Start Night. |
| §5 buildings | Treasury, Barracks, Chapel (Market is in the data, hidden until unlocks in M5). The 3D castle shows each level; plots you don't own yet are wooden frames. |
| §5 buys | Hire (cost + 3, 2nd +2, max 2, cost 1–3), Heal Castle (6 then 9, +6), Scout (4, every wave tonight), Hang Out (3 then 5, +6 bond; partner = Rested, +20 mana every fight). |
| §6 turn-ons | `RunFeatures` (data/day/run_features.tres): day 1 from run 2, Level Up from run 2, events and nerfs from run 3, Bounty from run 4. |
| §7 bond | Bond points on the profile (user://profile.json), +1 per win for each unit on the board at fight start (partner +2), Hang Out +6, partner events +5, max 40 a run, bars of 20 / 100, "Full for this run", "Bar full". |
| §3 gold log | Every day buy is its own gold-log line; the run log always adds up (tested). |

Numbers are data: `data/day/day_config.tres` (prices, limits, bond), `data/day/buildings/*.tres`,
`data/day/events/*.tres`. Event words come from `writing/events.csv`, the dawn line from
`writing/voiced_lines.csv` (a copy of `tools/voice/lines.csv`, because `tools/` is not in the game; a test fails
if the two differ).

## Choices made (open questions answered)

- **Event once a run.** The GDD doesn't say if an event can repeat. Each event happens at most once a run.
- **A Quiet Word rewards:** reply A gives +2 gold after fight 1, reply B gives 1 free reroll tonight (as in
  `writing/events.csv`).
- **Traitor in the Walls costs 6** (GDD). `writing/events.csv` said 9; fixed. Event prices on the card now
  always come from the data.
- **Hang Out with a unit not in tonight's list** swaps out the last unit of the same cost that no buy needs, so
  the list keeps 5/4/4/3/2 by cost. (On run 1 every unit is already in the list, so it gives bond only.)
- **Refugees** put their unit on the bench like a Hire, but don't count toward the 2 Hires.
- **Travelling Merchant** is not offered when tonight's start level is already 7.
- **Undo prices:** the nth buy of a kind always pays the nth price, so undoing the 1st drops the 2nd to the
  1st price, as the GDD says.
- **Bond from wins** is added when the night ends (the night replays from its log, so this can't double).

## Part 2: relics, chats, the Gallery and bond in the night

- **Relic pick** after nights 1–3 (GDD §4): run 1 picks 1 of 2 from the 4 simplest (Battle Standard +10%
  health, Whetstones +10% attack, Mana Crystals +10 start mana, Old Bell: a lost fight costs 1 less). Later
  runs pick 1 of 3. Then "Run saved. Good place to stop." [Next Day] [Quit to Menu]. The other 4 relics of
  the first 8 come with M4. Data: `data/day/relics/*.tres`, words in `writing/relics.csv`.
- **Bond chats** (GDD §7): at dawn, in the dawn order (your partner's waiting heart alone, else another
  romance option's heart, else up to 2 step chats). Pick 1 of 2 replies (both fine), see her answer and the
  SFW scene line. A Hang Out that fills a normal unit's step plays its chat right away. B skips (it stays
  in the Gallery).
- **Heart 3 challenge:** win a fight with her and 3 other units of her Heart 3 trait on the board (after
  Heart 2). It saves on the profile. Heart 3 waits for it even past 60 points.
- **Gallery** (start menu): every unit with its bar; open one to replay chats, see "new" ones, and the exact
  requirement of each locked step or heart.
- **Bond in the night:** after a won fight each unit that earned bond shows "⚑ +1" (romance options
  "♥ +2" as partner). The unit card shows the bond bar, "Full for this run", and the Heart 3 challenge.

![Relic pick](img/03a_relic_pick.png) ![Heart chat](img/03d_heart_chat_answer.png)
![Gallery](img/13_gallery_isolde.png)

## Part 3: controls, settings, the first night, the word check

- **Controls page** (Settings > Controls): every button action can move, on keyboard and on controller.
  Left/right picks keyboard or controller, A waits 5 s for the new button. A button another action
  already uses swaps with it, and the help line says what moved, so no action is ever left without a
  button. "Reset to default" puts the whole map back. The left stick stays the cursor stick. Saved in
  `user://settings.cfg` (`[bindings]`, only the moved buttons). Code: `scripts/core/key_bindings.gd`,
  `scenes/menus/controls_menu.gd`.
- **Legends follow the map:** every HUD hint ("A buy", "Hold R2 Ready"), the tutorial guide and the tips
  show the button the player picked. Tips use tokens like `{A}` in `writing/tips.csv`.
- **New settings:** stick deadzone, window (windowed / borderless / fullscreen), VSync, FPS cap, and
  "Show tips again".
- **Tips page** in the night's pause menu: every tip, its text under the list.
- **Run 1, night 1** has a fixed seed (`RunState.RUN1_NIGHT1_SEED`) and Shieldwall enemies, so every
  first-time player gets the same night. A locked test per romance option catches any change.
- **Tips inside a run:** buying, Night Effect, placing, combining, Level Up and the Midnight Bonus, each
  the first time it comes up, max 1 per prep or Midnight Bonus screen, 5 s in the message box. Nothing
  waits for them (an A press to close would eat a buy).
- **Word check:** a test reads every `writing/*.csv` cell, every building and relic card and every string
  in the game's code, and fails on "capped", "buff limit", "threat", "planned level", "tier" or "trait
  count" (whole words).

## Part 4: the partner perk pick

- At dawn of day 3, after the chats, you pick 1 open perk of your partner for the rest of the run
  (GDD §7). Heart 2 opens the first, Heart 4 the second. No open perk: no pick. Picked once a run,
  saved with the run, shown on the dawn card and the night card.
- **Isolde's perks** (the M3 art test): *Front Oath*, +25% health while she stands in the front row
  (counts toward the +30% limit); *Last Stand*, once a fight, when she drops under 30% health she takes
  40% less damage for 3 s. Words in `writing/partner_perks.csv`, data in `data/day/perks/`.
- Code: `PartnerPerkData`, `RunState.perk_choices()/pick_perk()`, `NightState._apply_perk()`, and the
  guard in `CombatSim._apply_hits()`.

## Part 5: no next dawn

Hearts and steps filled on the last night (a win or a lost run) play on the run-end screen, in the
dawn order, before the run-end card (GDD §7). Anything past the one-heart limit waits for the next
run's first dawn and shows "new" in the Gallery.

## Still to build in M3

Perks for romance options #2-#5 (M6, with their hearts). B2 day plans and the 4 extra relics are
being built in the M4 thread. Heart 5's boss challenge waits for bosses (M4). The Knight-Commander art test is on
Jorn's PC pipeline. Settings not built yet because nothing uses them: partner lines (voice playback
comes with M6), vibration, button icons, confirm pop-ups for selling a 2-star unit or losing the 10th bench unit.

## Tests and pictures

```
GODOT=godot tests/run_tests.sh       # tests/unit/test_day.gd: 30 day, run, relic and chat tests
xvfb-run -a -s "-screen 0 1280x800x24" godot --path . --rendering-driver opengl3 --resolution 1280x800 -s tools/dev/day_screens.gd -- out=docs/m3/img
xvfb-run -a -s "-screen 0 1280x800x24" godot --path . --rendering-driver opengl3 --resolution 1280x800 -s tools/dev/settings_screens.gd -- out=docs/m3/img
```

Part 3 and 4 tests: `tests/unit/test_m3_settings_and_run1.gd` (18 tests).

| | |
|---|---|
| ![](img/02_night_end_run_saved.png) | ![](img/03_dawn.png) |
| ![](img/04_event.png) | ![](img/08_scout.png) |
| ![](img/10_night_2_prep.png) | ![](img/11_run_end.png) |
| ![](img/15_run1_first_tip.png) | ![](img/19_controls_swapped.png) |
| ![](img/16_settings.png) | ![](img/20_tips_page.png) |
| ![](img/21_partner_perk_pick.png) | |
