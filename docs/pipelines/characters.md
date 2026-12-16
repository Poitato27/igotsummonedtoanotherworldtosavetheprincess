# Characters: units, enemies, companions

GDD §9: units get an 832 x 1216 portrait and a BiRefNet cut-out sprite; one LoRA per companion; units use a seed
plus fixed tags. GDD §7 per companion: 1 portrait, 1 board sprite, 5 SFW heart CGs, 1 LoRA.

## Units and enemies (no LoRA)

A unit is consistent because its **subject tags and seed are fixed**: write them down once and every re-render
gives the same character.

```
PY tools\art\gen.py portrait royal_archer "mature female, archer, royal guard, auburn braid, green hood, longbow, leather armor, confident smile" --n 8
PY tools\art\contact_sheet.py E:\AI\out\princess\portrait\royal_archer
PY tools\art\promote.py E:\AI\out\princess\portrait\royal_archer\royal_archer_734221_cutout.png art\units\royal_archer.png
PY tools\art\promote.py E:\AI\out\princess\portrait\royal_archer\royal_archer_734221_cutout.png art\units\royal_archer_token.png --resize 384x --yes
```

- `portrait` saves the full image and `_cutout.png` (transparent). The cut-out is the portrait in the shop and
  info panel and, downscaled, the board sprite.
- Enemy factions are reskins of one template set (GDD §4): generate the template unit once, then make each
  faction's version with `edit.py SOURCE --text "Same soldier, same pose, armour and tabard recoloured to <faction colours>, <faction emblem>"`. Same pose and framing means the board sprite swaps cleanly.
- Keep units' framing identical (`cowboy shot, looking at viewer, simple background, white background` is in
  the recipe) so cut-outs line up in the UI.

## Companions

Each companion needs to look like the same woman in a portrait, expressions, 5 CGs and the explicit pack.
That is what her LoRA is for. The steps:

### 1. Design her

```
PY tools\art\gen.py character_concept knight_commander "mature female, 34 years old, knight commander, short silver hair, grey eyes, small scar on cheek, plate armor, blue tabard with gold crown, longsword" --n 16
```

Pick one image: her **design reference**. Promote it to `art/companions/knight_commander/design.png` (it is the
truth for her look).

### 2. Build the LoRA dataset from that one image

FLUX.2 klein keeps a subject while changing pose, angle and framing, so one design becomes a varied dataset:

```
PY tools\art\edit.py art\companions\knight_commander\design.png lora_dataset --n 3
```

That gives about 30 shots (10 entries x 3 seeds). Reject any where her face, hair, build or outfit drifted or
where she reads younger; keep 20 to 30. Varied pose, angle, distance and light matter more than count.

### 3. Caption and train

```
PY tools\art\lora\make_dataset.py knight_commander kncmdr E:\AI\out\princess\edit\design
```

- Writes `images/*.png` + one `.txt` per image (`kncmdr, 1girl, solo, adult, mature female, <what varies>`)
  and `train.yaml` for [AI Toolkit](https://github.com/ostris/ai-toolkit) (MIT, runs locally on Windows).
- **Captions:** tag what varies (pose, view, framing, background, expression, outfit when it changes); leave out
  what defines her (hair, eyes, face, body) so the trigger word learns it. Read every `.txt`.
- **Settings** (in `train.yaml`, from published Illustrious character runs): SDXL, rank 16 / alpha 16,
  conv 8, lr 7e-5, AdamW 8-bit, batch 2 x grad-accum 2, 2,500 steps, 768 and 1024 buckets, save every 250,
  text encoder frozen, trained on the same WAI checkpoint the art uses (LoRAs only transfer within a model
  family).
- Train: `python run.py <path>\train.yaml` in AI Toolkit's venv (about 1 h on the 4080; close ComfyUI).

### 4. Pick the step

Copy 3 or 4 saved steps (e.g. 1,500 / 2,000 / 2,500) into `ComfyUI\models\loras\`, then for each:

```
PY tools\art\gen.py companion knight_commander "kncmdr, mature female, standing on castle wall at night, smiling" --lora knight_commander_000002000.safetensors:0.8 --seed 1000 --n 4
```

Same seeds across steps. Pick the earliest step that holds her face and outfit at strength 0.7 to 0.9 without
copying the dataset's poses. Rename it `knight_commander.safetensors`. Record the trigger, step and strength
in `art/companions/knight_commander/README.md`. LoRA files stay out of git (they are tools, not game files);
keep the dataset folder and `train.yaml` backed up beside them.

### 5. Portrait, expressions, CGs

```
PY tools\art\gen.py companion knight_commander "kncmdr, mature female, looking at viewer, hand on sword hilt, light smile" --lora knight_commander.safetensors:0.8 --n 8
PY tools\art\edit.py <picked portrait>.png expressions --n 2
PY tools\art\gen.py cg kc_heart1 "kncmdr, mature female, sitting on the battlements at dawn, sharing bread, sunrise, castle below" --lora knight_commander.safetensors:0.8 --n 8
```

- The **expressions** set gives neutral, smile, laugh, blush, angry, worried, sad, surprised, plus two helper
  frames: `eyes_closed` (blink) and `mouth_open` (lip flap). All from the same picture, so swapping frames
  animates her (`PortraitAnimator`). Cut each out with the portrait recipe's BiRefNet branch, or promote the
  full frame when the bark box shows the background.
- **CGs**: 5 SFW heart CGs per companion (GDD §7). Scene text and the explicit versions are separate; mark the
  explicit ones `[ADULT SCENE: Knight-Commander, heart 3, <context>]` in the scene script.

## Asset list per companion (where each file goes)

| Asset | Recipe / tool | File |
|---|---|---|
| Design reference | `character_concept` | `art/companions/<id>/design.png` |
| Portrait + cut-out | `companion` | `art/companions/<id>/portrait.png` |
| Expressions (8) + blink + mouth | `edit.py expressions` | `art/companions/<id>/expr_<name>.png` |
| Board sprite | cut-out, `--resize 384x` | `art/companions/<id>/token.png` |
| 5 SFW heart CGs | `cg` | `art/companions/<id>/cg_heart<N>.png` |
| LoRA | AI Toolkit | `ComfyUI/models/loras/<id>.safetensors` (not in git) |
| Voice | `tools/voice` | `audio/vo/<id>/*.ogg` |
