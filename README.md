# I Got Summoned to Another World to Save the Princess

Working title. An adult medieval castle-defence autobattler for PC and Steam Deck, made in Godot 4 (GDScript,
statically typed). Every night enemies assault the castle and you fight them TFT-style; every day you build up
the castle; between runs you unlock units, upgrades and companions. All characters are adults.

The design source of truth is the GDD (kept outside this repo for now).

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
scripts/              game code (presentation/ holds the pipeline-facing nodes)
tools/                asset pipelines (not exported)
docs/pipelines/       how to make every kind of asset
pipeline.toml         where the local tools are
```
