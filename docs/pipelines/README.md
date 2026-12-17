# Asset pipelines

Every asset the game ships is made with tools in this repo, from a prompt or a Blender script to a file in
`art/` or `audio/`, with a record of how it was made. A person can run every step from a terminal; nothing
depends on a chat with an AI.

| Pipeline | What it makes | Main tools | Doc |
|---|---|---|---|
| ComfyUI link | The bridge to the local ComfyUI install | `pipeline.toml`, `tools/comfy/` | [comfyui.md](comfyui.md) |
| Art direction | The house style, the adult-only guard, the review checklist | `tools/art/style.toml` | [art-direction.md](art-direction.md) |
| Concept art | Sketches to choose a direction, for anything | `gen.py concept`, `character_concept` | [art-direction.md](art-direction.md#concept-art) |
| Characters | Unit portraits and cut-out sprites, companions, expressions, companion LoRAs, SFW CGs | `gen.py portrait/companion/cg`, `edit.py expressions`, `lora/make_dataset.py` | [characters.md](characters.md) |
| Concept to Blender | Castle buildings, towers, walls, props as sprites in every state | `edit.py studio`, `template3d.py`, `tools/blender/` | [concept-to-blender.md](concept-to-blender.md) |
| Ambience ("alive" images) | Backgrounds in every time of day and weather, card flavour art, moving torches and banners | `gen.py background/card`, `edit.py time_of_day/weather`, `make_motion_mask.py`, `AliveBackground` | [ambience.md](ambience.md) |
| Talk puppet | Heroine chats and scenes: layered Godot puppet, 7 small mouths, lip sync (no Live2D) | `tools/puppet/` (See-through, klein, Rhubarb) | [talk-puppet.md](talk-puppet.md) |
| Voice lines | Every companion bark and the antagonist, voiced, with lip flap | `tools/voice/` (Qwen3-TTS) | [voice.md](voice.md) |
| Sound and music | UI, shop and fight sounds, music loops, ambience; stand-ins made from code, better music with ACE-Step 1.5 | `tools/audio/` (`bake.py`, `add.py`), `AudioManager` | [audio.md](audio.md) |
| Provenance | Seed and workflow log, hand review, shipped-file check | `promote.py`, `check_art.py` | [provenance.md](provenance.md) |

Proposed GDD text for these decisions: [gdd-changes.md](gdd-changes.md).

## One-time setup (dev PC)

1. ComfyUI is installed at `E:\AI\ComfyUI` with the models listed in `pipeline.toml` (all present on Jorn's PC
   on 16 Dec 2026). On another machine copy `pipeline.toml` to `pipeline.local.toml` and change the paths.
2. Start ComfyUI: `E:\AI\ComfyUI\start-comfy.bat`. Check the link:
   ```
   E:\AI\ComfyUI\.venv\Scripts\python.exe tools\comfy\doctor.py
   ```
3. Blender 4.2 LTS or newer on the PATH (or set `[paths].blender`).
4. Voice: the Python 3.12 venv at `E:\AI\qwen-tts\.venv` (from Flagship) plus `pip install pyloudnorm`.
   See `tools/voice/requirements.txt`.

Below, `PY` means `E:\AI\ComfyUI\.venv\Scripts\python.exe`, `VPY` means `E:\AI\qwen-tts\.venv\Scripts\python.exe`.
Run every command from the repo root.

## The rules every pipeline follows

- **Candidates outside, picks inside.** Generators write to `[paths].out` (`E:\AI\out\princess`). Only a
  picked, reviewed file is copied into `art/` by `promote.py`. The repo never fills with rejects.
- **Everything is logged.** Every generation appends one line to `tools/art/log/generations.jsonl` and writes a
  `.json` sidecar beside the image: workflow, graph hash, model, LoRA, seed, prompt, parent image for edits.
  Same seed and same graph hash give the same image.
- **Every shipped image is reviewed by hand** against the checklist in `promote.py` (adult-only, content rules,
  no real people, style). `check_art.py` fails if an image in `art/` skipped that.
- **Adults only, SFW in the repo.** Character prompts must say `mature female` or `mature male`; minor-coded
  words are refused; every repo recipe has `nsfw` in its negative. The explicit content pack is a separate
  deliverable: its prompts and lines live outside git (`prompts_private/`, `tools/voice/*_private.csv`) and
  are written by Jorn. In design docs and scripts it appears only as `[ADULT SCENE: <who>, <context>]`.
- **Scripts over hand edits** where it matters for consistency: Blender models are built by scripts, voices are
  designed once and locked by a reference clip, the house style is one file.

## Folder map

```
pipeline.toml                 local tool paths (pipeline.local.toml overrides, not in git)
tools/                        never exported with the game (.gdignore)
  common/                     config and provenance helpers
  comfy/                      client.py, doctor.py, workflows/*.json (API format, titled nodes)
  art/                        gen.py, edit.py, paintover.py, template3d.py, contact_sheet.py, promote.py,
                              check_art.py, make_motion_mask.py, style.toml, variants.toml, lora/, log/
  blender/                    lib/castlelib.py, build/<name>_build.py, render_sprites.py, models/*.blend
  voice/                      lines.csv, voices.json, bark_keys.toml, scaffold.py, bake.py, check.py,
                              transcribe.py, ref/ (locked voices)
art/                          shipped images + provenance.json; shaders/
audio/vo/                     baked voice lines + vo_manifest.json
scripts/presentation/         AliveBackground, PortraitAnimator, VoLibrary (game side of the pipelines)
```
