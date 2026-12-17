# M6: romance and bonds (first 5 options)

Most of the bond system came in with M3 (hearts, chats, voiced line texts, partner events, the Gallery).
M6 adds what the first 5 romance options still needed, and puts the real 3D unit models in the game.

- Proposed GDD text: **[gdd-changes.md](gdd-changes.md)**.

![Real models on the prep board](img/01_real_models_prep.png)
![Real models in a fight](img/02_real_models_fight.png)

## What is new

| Part | Where |
|---|---|
| 8 new partner perks (Maren, Greta, Elodie, Sera); 10 in total | `data/day/perks/`, `writing/partner_perks.csv` |
| 4 new perk kinds: back row stat, start mana, gold per win, ally trait stat | `scripts/data/partner_perk_data.gd`, `scripts/night/night_state.gd` |
| Heart 5 paths (night 4 boss with her, 3 boss wins with her, 2 runs to night 4 as partner) | `scripts/day/run_state.gd`, `scripts/day/profile.gd`, `scripts/day/bond_rules.gd` |
| Heart 5 progress on the run-end "More" page | `scenes/day/day_screen.gd` |
| Gallery "About" page per unit, Step 2 outfit pick | `scenes/menus/gallery.gd`, `scripts/presentation/unit_model.gd` |
| Content pack check, Adult content setting | `scripts/core/content_pack.gd`, `scripts/core/settings.gd`, `scenes/menus/settings_menu.gd` |
| Lord Malgrave's line before each boss + Heart 3 taunts | `scripts/presentation/leader_lines.gd`, `scenes/night/night_screen.gd` |
| Voiced line playback (`Audio.voice`): dawn lines and Malgrave, once baked | `scripts/audio/` |
| The 28 real unit models (`art/units3d/<id>/<id>.glb`) | from the art pipeline; tests check that each one loads and passes the model check |
| Full-run sims: `unlocks=0` now means a real run-N profile (free units after run 1 open), `perk=<id>` forces a perk | `scripts/bots/run_sim.gd` |
| Tests (14 new) | `tests/unit/test_m6.gd`, `tests/unit/test_playable.gd` |

## How to see it

- **Real models:** start any night. Every unit you own is its real model now; enemies are still stand-ins.
- **Perks:** reach Heart 2 (and Heart 4) with your partner; at dawn of day 3 pick one.
- **Gallery:** start menu → Gallery → a unit. "About" shows who she is. A normal unit at Step 2 gets
  "Outfit · Step 2 outfit (A to change)"; until the outfit art exists it shows the unit in other colors.
- **Malgrave:** the prep panel of a boss fight shows his line (and a taunt after a new Heart 3).

## Voices

`tools/voice/check.py --unwritten`: all 235 lines (28 for each of the 8 romance options + 11 for Malgrave)
are written. None are baked yet. Baking runs on the voice PC (`tools/voice/bake.py`, Qwen3-TTS), into
`audio/vo/<speaker>/<key>.ogg`; the game plays a line as soon as its file is there.

## Choices made

- **Perks are side-grades from shared effects**, one simple rule each, so a perk card fits in one line.
  Heart 2 perks help her; Heart 4 perks help her team (Maren: Mages, Greta: Archers, Elodie: Knights).
- **Heart 5 counters start at Heart 4** (Heart 3 done and 80+ points), as the GDD says; a won final-boss
  retry counts as beating the night 4 boss.
- **Outfits are for normal units** (their Step 2 reward). Romance options get scenes and perks instead.
- **The base game never holds adult text.** The pack is a separate `adult_pack.pck`; the settings row only
  shows when it is there.
- **Sims and unlocks:** before the "6 traits a night" fix (#19), all 10 unlockable units open made B2 with
  Maren win only 7.5% of 200 runs (40.5% with the run-3 set). The perk and partner checks here use a run-3
  profile (`unlocks=0`).

## Part 2: heart scenes and what she remembers (17 Dec)

![A heart scene page](img/heart_scene_page.jpg)

- **Heart scenes play in the game.** After a heart chat (reply, her answer), her full scene from
  `writing/scenes.csv` plays in pages next to her painting (the stand-in for her talk puppet). A or a click
  turns the page, B skips. A stage note like `[The gate, past midnight.]` starts a new page and shows in
  italics. All 40 scenes (8 heroines × 5 hearts) are in; the Gallery plays them again.
- **The `[ADULT SCENE: ...]` mark never shows.** With the content pack on, the pack's text takes its place
  (key `scene_<unit>_heart<N>`, or the old chat key).
- **She remembers** (`Profile.heart_memory`, plus this run while she is your partner):
  - your reply in her Heart 2 chat → her Heart 5 scene recalls it (`{recall}`, reply A or B);
  - the asks you did with her → her Heart 4 chat starts with the sentence that names the ask you did most
    (ties: lower template), else her general sentence;
  - the worries she told you (A Quiet Word) → her Heart 4 scene's `{worry_passage}` is the worry you heard
    most (none or a tie: her main worry).
- The run keeps `ask_log` and `worry_log`; they go to the profile when the run ends (also when a saved run is
  quit). Tests: `tests/unit/test_m6_hearts.gd`.
- Fix: the chat's dark backdrop had 0 size on the day screen; it now covers the screen.

## Part 3: her lines, signature asks, advice and the why line (17 Dec)

- **Her short lines** (`scripts/day/partner_lines.gd`, GDD §7):
  - text lines in 3 sets by heart level, with no repeat until every line of that kind in her set has played (`Profile.lines_played`): end-of-night (on the night end card; night 1 shows the hook line "Your army is gone at dawn. She stays."), Hang Out (with her) and "we lost a fight" (the first lost fight of a night);
  - voiced: the reacting dawn lines take the place of her dawn line, in this order: Breached, ask done, 10+ castle lost, no fight lost. Her run-end line is picked by castle state on a win and by the night on a loss. Her heart line opens each heart chat.
- **Normal units' Hang Out lines** come from the pool for their first class.
- **Welcome chat**: run 1, day 2 dawn, first and only once.
- **Story text** (`writing/story.csv`): the intro opens run 1 night 1 ("Greywall"); the run-end title and text use the won / lost story lines.
- **Signature asks** (template 6): roll at most once a run, on night 3 or 4, and count toward the 4. Each one is checked from new fight counters on `FightResult` (her casts, kills, last kill, damage taken, end health, units lost, back row hit; not in the event hash). All asks now use her own words from `writing/asks.csv`, and a done ask shows her `done` line.
- **Why line** (`scripts/night/why_line.gd`, GDD §4): on a loss, her advice (first of 9 checks) or rules 1-5. On a win: "Isolde did 42% of your damage." New setting **Her advice**: runs 1-5 / always / off.
- Tests: `test_m6_lines.gd`, `test_m6_asks_advice.gd`.

## Part 4: settings from GDD §10 (17 Dec)

New rows in Settings (all saved in `user://settings.cfg`):
- Voice on/off (subtitles always show).
- Fight speed x0.5 / x1 / x2 (R2 cycles through x0.5 only when the setting starts there).
- Press-twice time 0.5 / 1.0 / 1.5 s.
- Fight result: moves on (2 s) / longer (4 s, 6 s on a loss) / wait for A.
- Line display time x1 / x1.5 / x2 (the reading-time rule).
- Her advice: runs 1-5 / always / off.
- Partner lines: all / fewer (dawn and run end only) / off.
- Confirm selling 2★+.
- Cursor repeat slow / normal / fast.
- Reduced motion (no cut-in, the hub painting stops moving).
- Skip scenes (nothing plays by itself, all waits in the Gallery).
- Gallery on the title menu: show / hide.

Not built yet (they need art or effects that don't exist yet): high contrast, color-blind field accents,
shake and flash sliders, vibration, button icon sets, subtitle background.

Also: An Old Friend is off (`enabled = false`; cut in v1.9), so 5 events are in play.

## Part 5: New this run card, first-time bosses, speed cycle (17 Dec)

- **New this run** (GDD §6, D45): on night 1 of runs 2-4, a card lists that run's new things from
  `writing/new_this_run.csv` (max 2 per run) before the night card. Veteran starts skip it. The rows were
  rewritten for v1.9: run 2 Level Up + Hire, run 3 events + her asks, run 4 Bounty + starting perks.
- **First-time boss:** skip to result is off the first time you meet a boss, and the help line says
  "Watch this one". `Profile.bosses_met` remembers each boss. Any Assist still allows the skip.
- **Fight speed:** tapping R2 in a fight cycles x1 → x2 → x0.5.

## Part 6: change Assist at a dawn (17 Dec)

The day's pause menu has 3 Assist rows: castle health, enemy strength and retry a lost night (GDD §6).
A change is saved on the run at once and counts from tonight. Any Assist puts the run on Normal.
