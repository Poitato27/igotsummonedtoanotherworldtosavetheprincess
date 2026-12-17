# I Got Summoned to Another World to Save the Princess

Working title. An adult medieval castle-defence autobattler for PC and Steam Deck, made in Godot 4 (GDScript,
statically typed). Every night enemies assault the castle and you fight them TFT-style; every day you build up
the castle; between runs you unlock units, upgrades and companions. All characters are adults.

The design source of truth is the GDD (kept outside this repo for now).

## Play it

Open `project.godot` in **Godot 4.8** and press F5. The start menu opens on the painted castle hub. Fights play on a painted 2D field
(painted unit cut-outs on a hex board, heraldic shield tokens where art is still missing). Pick
**Tutorial (start here)** for a guided first night, or **Play a night**.

- **A full run** (New run): the day shop, buildings, events and bond between nights: **[docs/m3/README.md](docs/m3/README.md)**.
- Bosses, the final boss retry, Bounty, 8 relics and the full-run balance tests: **[docs/m4/README.md](docs/m4/README.md)**.
- Partner perks, Heart 5, Gallery pages and outfits, Adult content setting, heart scenes, her lines and asks: **[docs/m6/README.md](docs/m6/README.md)**.
- The board, the Heraldry UI and the tutorial (first built in 3D, now drawn as the painted field): **[docs/playable/README.md](docs/playable/README.md)**.
- Shop, night flow, saves, Settings and controls: [docs/m2a/README.md](docs/m2a/README.md).
- Test bots, the run sim and the big test runs (balance results): [docs/m2b/README.md](docs/m2b/README.md).
- The fight rules: [docs/m1/README.md](docs/m1/README.md).
- Old 3D unit model contract (not used by the painted field): [docs/pipelines/unit-models.md](docs/pipelines/unit-models.md).

```
GODOT=/path/to/godot tests/run_tests.sh    # GUT tests (prints TESTS_RUN)
godot --headless --path . --script res://tests/sim/run_sim.gd -- mode=smoke runs=200   # 200 bot runs + replays
```

## Reviews

How every change is checked (CI, self-check, code review rounds, the build panel before Jorn plays, the fix list),
built on what worked in Flagship: **[docs/review/README.md](docs/review/README.md)**. Review shots of every screen at
Deck, 1080p and 4K: `tools/review/shots.sh`.

## Asset pipelines

Everything the game ships is made with tools in `tools/`, runnable by a person from a terminal:
ComfyUI art (concept, units, companions, backgrounds, card art), concept-to-Blender building sprites,
voice lines (local Qwen3-TTS) and "alive" backgrounds. Start at **[docs/pipelines/README.md](docs/pipelines/README.md)**.

Quick check on the dev PC (ComfyUI running):

```
E:\AI\ComfyUI\.venv\Scripts\python.exe tools\comfy\doctor.py
```

## Layout

```
art/                  shipped images (+ provenance.json), fonts, UI icons (ui/drawn/), unit paintings (units2d/),
                      field plates (field/), shop card art (cards/), old 3D models (units3d/, unused), shaders
audio/                voice lines (vo/), music, sfx, ambience
project.godot         Godot 4.8 project (main scene: scenes/menus/start_menu.tscn)
data/                 game data as .tres Resources (units, traits, enemies, EconomyConfig)
scenes/               screens (menus/: start menu + Settings, night/: the night screen, the painted field board, shop bar,
                      tutorial, day/: the day screen and the painted hub)
scripts/              game code: core/ (RNG, hex grid, input), data/, combat/ (headless CombatSim),
                      night/ (waves, prep), day/ (run, day shop, bonds, saves), presentation/ (UI theme, unit models, portraits),
                      bots/ (test bots + run sim)
tests/                GUT tests, sims, replay fixtures (replays/), run_tests.sh
addons/gut/           GUT 9.7.1 test framework
tools/                asset pipelines (not exported)
docs/pipelines/       how to make every kind of asset
docs/m1/              the fight prototype: how to play, choices, GDD text to update
docs/m2a/             one full night with the shop: how to play, shop math, GDD text to update
docs/m3/              the day and the full run: how to play, choices, GDD text to update
docs/m4/              bosses, retry, Bounty, relics, full-run sim results (+ raw CSVs), GDD text
docs/m6/              romance and bonds for the first 5 options, real unit models, GDD text
docs/playable/        the board, real UI and the tutorial (first 3D, now painted 2D): what is new, choices, GDD text
docs/m2b/             bots, run sim, big test run results (+ raw CSVs), GDD text
pipeline.toml         where the local tools are
```
