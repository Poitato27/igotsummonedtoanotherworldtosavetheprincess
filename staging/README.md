# Art staging (unreviewed)

Nothing in this folder is reviewed or shipped. It holds **contact sheets** of batch 1, the scripts that made
batch 1, and the style guide draft. Full-size candidates and their provenance sidecars stay on the dev PC in
`E:\AI\out\princess\` (pipeline rule: candidates outside the repo, picks inside). Every candidate has a line in
`tools/art/log/generations.jsonl`.

Why not `art/staging/`: `check_art.py` fails on any image under `art/` that was not promoted, so staging lives
outside `art/`. This folder has a `.gdignore`, so Godot never imports it.

## How to review

1. Open a sheet in `staging/sheets/`. File names on each tile are `<name>_<seed>.png`.
2. Pick, then promote the full-size file from `E:\AI\out\princess\...` with `tools\art\promote.py` (it asks the
   six review questions). For a companion design reference: `art/companions/<id>/design.png`.
3. Reject freely: the seeds are logged, nothing is lost.

## What batch 1 contains

| Group | Folder under `E:\AI\out\princess\` | Count | Sheet |
|---|---|---|---|
| Style samples | `concept/style_*`, `character_concept/style_unit_lineup` | 12 | `sheets/style_*.jpg`, `style_guide.jpg` |
| Romance options (8) | `character_concept/<id>` | 12 each | `sheets/romance_<id>.jpg` |
| Other units (20, writing roster) | `character_concept/<id>` | 6 each | `sheets/unit_<id>.jpg` |
| Backgrounds | `background/<name>` (+ `_final` 2560x1600) | 4 each | `sheets/bg_<name>.jpg` |
| Building concepts | `concept/<building>` | 6 each | `sheets/building_<name>.jpg` |
| Building sprites (Blender) | `blender/<building>` | every state, day and night | `sheets/blender_<name>.jpg` |
| Sprite paintovers | `paintover/<building>_<state>_<light>` | 2 each | `sheets/paintover_<name>.jpg` |
| Companion LoRA datasets (provisional) | `edit/<design stem>` | 30 each | `sheets/lora_<id>.jpg` |

Scripts: `batch1_jobs.py` (concepts, backgrounds), `batch1_paintover.py` (sprite paintovers),
`batch1_lora.py` (datasets). Fixed seeds: a rerun gives the same images.

## Unit roster

Unit concepts follow the writing roster (`writing/roster.csv` in PR 1, copied to `staging/roster_from_pr1.csv`):
all 28 units with names, ages and looks. `batch1_roster.py` turns each `look` into a prompt. An earlier
working roster of my own (in `batch1_jobs.py`, group `units`) was stopped before it ran and is superseded.

Note: the gate and towers are no longer on the combat board, so the gatehouse and archer tower sprites are for
the day castle view only.
## Style guide (draft)

See `style_guide.md`.


## Where batch 1 stopped (paused 16 Dec 2026, 16:00, PC needed)

Done: style samples, all 8 romance options (12 each; Isolde rerun without the head crown), 9 of 20 normal units,
5 backgrounds, 6 building concepts, Blender sprites and paint-overs for 6 buildings, LoRA dataset for Maren
(30 shots; Greta's stopped at 16 of 30).

To resume (start ComfyUI first):

    PY staging\batch1_roster.py flame_high_priestess elven_ranger castle_spy elven_knife_dancer elven_druid smoke_runner elven_spellsinger elven_blademaster crossbow_captain moonbow spymaster
    PY staging\batch1_lora.py merc_captain royal_physician flame_spellblade gate_warden wildfire_scout

Then pick designs for Isolde and Astrid, add them to PICKS in batch1_lora.py and run those two.
LoRA picks in batch1_lora.py are Claude's provisional picks, not Jorn's.

Jorn's design picks (16 Dec): Isolde = knight_commander_700003.png, Astrid = winter_duchess_707003.png. Both are in PICKS.

## Round 2 (16 Dec evening)

- All 28 units have concepts (6 each, romance 12) and a rigged, animated .glb in `staging/units3d/<id>/` that passes
  `tools/art/check_unit_model.gd` (Kaelen, elven_blademaster, retrying after a TRELLIS timeout).
  Built by `tools/blender/build/unit_model_build.py` (`staging/units3d_build_all.py` runs it and the checker).
  Known limits of this scripted first pass: long weapons and capes stretch in big swings (weights are by
  distance to bones), and TRELLIS textures carry a little baked light. An attempt to make held weapons rigid
  (weld + hand-only weights) made it worse and was reverted.
- LoRA datasets for all 8 romance options: `E:\AI\out\princess\edit\<id>_<seed>\` (30 shots each), sheets in
  `sheets/lora_*.jpg`. Leave `apose_91000.png` (the 3D reference shot, in the same folder) out of the dataset.
- Music: `music_jobs.py` makes ACE-Step 1.5 takes from `tools/audio/prompts.toml` into
  `E:\AI\out\princess\audio\<track>\`. Pick one per track, then `tools/audio/add.py` (docs/pipelines/audio.md).
- Music takes made (19:25): 6 per loop, 4 per stinger, in `E:\AI\out\princess\audio\<track>\`. ACE-Step
  returned about twice the asked length (fine for loops: add.py cuts them). Silent takes to skip:
  night_card_809002, night_lost_808000, night_lost_808003, win_805002.
