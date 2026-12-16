# Art direction, concept art and review

## House style

One fixed style prefix (GDD §9) lives in `tools/art/style.toml` `[style]`:

- **Quality tags** (Illustrious convention): `masterpiece, best quality, amazing quality, very aesthetic, absurdres, newest`.
- **House line:** medieval fantasy, painterly anime illustration, soft cel shading, clean lineart, warm
  torchlight against cool moonlight. Nights are the fights, days are the castle: the palette is built for both.
- **Palette** (shared with Blender, `tools/blender/lib/castlelib.py` `PALETTE`): warm limestone `#b9ae9c`,
  dark stone `#7d7468`, wood `#7a5233`, royal red roofs `#a8473a`, slate `#4f5a6b`, iron `#3d4048`, crown
  blue `#2f4f9e` (the player's banners), gold `#d9a640` as trim only, fire glow `#ffb347`.
- **Readability first** (GDD §9): board tokens carry pips and rings, so a portrait never has to be read at
  token size. Silhouettes over detail for sprites.

Change `[style]` only on purpose and for everything; the log keeps the old prompt for every old image.

## Sizes

| Use | First pass | Hires | Shipped |
|---|---|---|---|
| Unit / companion portrait | 832 x 1216 | x1.5 | 1248 x 1824, plus cut-out |
| Board sprite | from the cut-out | | downscaled on promote (`--resize 512x`) |
| Background, CG | 1344 x 832 (16:10 bucket) | x1.5 | 2560 x 1600 (ESRGAN anime x4, Lanczos, centre crop) |
| Card flavour art | 1152 x 896 | x1.25 | 1440 x 1120 |

The game's reference screen is 1280 x 800 (Steam Deck); art is made at 2x so it stays sharp at 1080p and
1440p. 1344 x 832 replaces GDD v1.1's 1216 x 832 for backgrounds and CGs: it is the SDXL bucket closest to 16:10,
so less is cropped.

## Concept art

Concept art is for deciding, not shipping. Make many, cheaply, and pick.

```
PY tools\art\gen.py concept castle_gate "castle gatehouse at night, portcullis, two round towers, torches, siege ladders against the wall" --n 8
PY tools\art\gen.py character_concept knight_commander "mature female, knight commander, short silver hair, scar on cheek, plate armor with blue tabard, longsword, stern" --n 12
PY tools\art\contact_sheet.py E:\AI\out\princess\character_concept\knight_commander
```

- Prompt with Danbooru tags for Illustrious (`gen.py` adds the style, the adult tag and the negatives).
- Iterate on the subject with a fixed `--seed` to see what a tag changes; switch seeds to explore.
- A picked concept becomes the **design reference**: for a character, the source of her portrait and LoRA
  dataset (characters.md); for a building, the input to the Blender flow (concept-to-blender.md).
- Write the pick down where the asset is defined (the unit's `.tres` notes or the build script header):
  file name and seed.

## Adult-only guard and content rules

From GDD §7: every character is an adult (companions 21+), never anything minor-coded; no incest, coercion,
captivity, monsters, real people. The pipeline enforces what it can and the review covers the rest:

1. `gen.py` refuses a prompt with any word in `[guard].refuse` (child, teen, loli, school uniform, petite, ...).
2. Character recipes must name `mature female` or `mature male`; `adult` is always added.
3. Every recipe's negative carries the age terms and `nsfw, nude, explicit`.
4. `promote.py` asks the review questions for every image before it enters `art/`:
   adult face and proportions; no child-coded items; not explicit and nothing banned; no real likeness, logo or
   watermark; no anatomy errors at game size; matches the style.
5. Never train or use a LoRA of a real person (GDD §9).

The separate explicit content pack: its prompts stay in `prompts_private/` (ignored by git) on the dev PC, and
its images go through the same review before they enter the pack. Design documents refer to its scenes only
as `[ADULT SCENE: <who>, <context>]`.

## Picking and shipping

```
PY tools\art\contact_sheet.py E:\AI\out\princess\portrait\archer_f
PY tools\art\promote.py E:\AI\out\princess\portrait\archer_f\archer_f_123456_cutout.png art\units\archer_f_portrait.png
python tools\art\check_art.py
```

See [provenance.md](provenance.md).
