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
