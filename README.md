# I Got Summoned to Another World to Save the Princess

Working title. An adult medieval castle-defence autobattler for PC and Steam Deck, made in Godot 4 (GDScript,
statically typed). Every night enemies assault the castle and you fight them TFT-style; every day you build up
the castle; between runs you unlock units, upgrades and companions. All characters are adults.

The design source of truth is the GDD (kept outside this repo for now).

## Play the fight prototype (M1)

Open `project.godot` in **Godot 4.8** and press F5. How to play, controls, tests and the choices made:
**[docs/m1/README.md](docs/m1/README.md)**.

```
GODOT=/path/to/godot tests/run_tests.sh    # GUT tests (prints TESTS_RUN)
```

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
art/                  shipped images (+ provenance.json), shaders
audio/                voice lines (vo/), music, sfx, ambience
project.godot         Godot 4.8 project (main scene: scenes/night/fight_prototype.tscn)
data/                 game data as .tres Resources (units, traits, enemies, EconomyConfig)
scenes/               screens (night/: the fight prototype)
scripts/              game code: core/ (RNG, hex grid, input), data/, combat/ (headless CombatSim),
                      night/ (waves, prep), presentation/ (pipeline-facing nodes)
tests/                GUT tests, sims, run_tests.sh
addons/gut/           GUT 9.7.1 test framework
tools/                asset pipelines (not exported)
docs/pipelines/       how to make every kind of asset
docs/m1/              the fight prototype: how to play, choices, GDD text to update
pipeline.toml         where the local tools are
```
