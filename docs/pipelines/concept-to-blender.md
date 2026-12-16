# Concept to Blender: buildings, towers, walls, props

Flagship's lesson: **concept art first, then build the model in Blender by script, with an image-to-3D mesh only
as a shape guide.** Nothing from the image-to-3D model ships; the clean model is built in code so it can be
changed, re-rendered and kept consistent. This game is 2D, so Blender's output is **sprites**: every state of a
building rendered from one fixed game camera, then painted over into the anime house style.

Why Blender for buildings and not plain image generation: the gate and towers have levels and damage states
(GDD §4: structures carry damage, destroyed towers return at 25%), the day castle grows building by building, and
all of them must share one camera, one scale and one footprint. Generated images drift in angle and size between
states; a model rendered four ways does not.

## The steps

| # | Step | Tool | Time |
|---|---|---|---|
| 1 | Concept, pick one | `gen.py concept` | ~10 s per image |
| 2 | Neutral studio shot of the pick | `edit.py <pick> studio` (or `gen.py studio_ref` from words) | ~5 s |
| 3 | 3D template from that one image | `template3d.py` (TRELLIS.2) | ~100 s |
| 4 | Build the model by script, template beside it | `tools/blender/build/<name>_build.py` on `castlelib.py` | 30 min tower, 2 h gatehouse |
| 5 | Render every state from the game camera | `tools/blender/render_sprites.py` | ~1 min |
| 6 | Paint over into the house style | `paintover.py` (img2img, denoise 0.3) | ~10 s per sprite |
| 7 | Review and ship | `contact_sheet.py`, `promote.py` | |

### 1 to 3: from idea to template

```
PY tools\art\gen.py concept archer_tower "round stone archer tower, red conical wooden roof, blue banner, arrow slits, castle wall" --n 8
PY tools\art\edit.py E:\AI\out\princess\concept\archer_tower\archer_tower_51234.png studio --only studio --n 2
PY tools\art\template3d.py E:\AI\out\princess\edit\archer_tower_51234\studio_7781.png archer_tower --faces 80000 --tex 2048
```

- A three-quarter view from the front and above works best for TRELLIS.2 (Flagship).
- `studio_ref` (Z-Image Turbo) is the alternative when you describe a building in words instead of picking a
  painted concept: it gives clean, evenly lit shapes, which TRELLIS reads better than painterly art.
- The GLB is a **reference only**: lumpy, badly topologised, baked light. Look at its silhouette and proportions.

### 4: build by script

Start from `tools/blender/build/archer_tower_build.py` (copy it, rename, change the `build_*` functions).

```
blender -b --factory-startup -P tools/blender/build/archer_tower_build.py -- --template E:\AI\out\princess\template3d\archer_tower\archer_tower.glb
```

- Helpers in `castlelib.py`: `box`, `cylinder`, `cone` (roofs), `crenellations` (round tops), `wall_merlons`,
  `banner` (pointed or torn), `rubble`, `mat` (cel material in the shared palette), `import_template`.
- One collection per **state**: `state_lv1`, `state_lv2`, `state_damaged`, `state_broken`. Each state is the
  complete model in that look (copy parts with `copy_into` when states share most of it).
- The template sits in a hidden `template` collection as wireframe: open the `.blend` in Blender to compare.
- Re-running the build script overwrites hand edits. Either keep the model in code (preferred: consistent,
  reviewable diffs) or, after hand-editing the `.blend`, only render. Commit the `.blend` either way.

### 5: render the sprites

```
blender -b --factory-startup -P tools/blender/render_sprites.py -- --blend tools/blender/models/archer_tower.blend --name archer_tower
```

Writes `E:\AI\out\princess\blender\archer_tower\archer_tower_<state>_<day|night>.png` and `archer_tower.sprite.json`.

**The camera is fixed for the whole game:** orthographic, 35 degrees above the ground, looking from the front
(-Y), 96 px per metre at the 2x art size (one 2 m hex = 192 px). Every model shares it, so sprites have one
scale. Change `ELEVATION`, `AZIMUTH` or `PX_PER_M` in `render_sprites.py` only together with re-rendering
every model.

All states of one model share one canvas and one **anchor** (`sprite.json` `anchor`: the pixel under the
model's origin, the centre of its footprint on the ground). In Godot set the `Sprite2D` `offset` to
`-anchor` (or `centered = false` and `position -= anchor`) so swapping states never moves the building.

Day and night lighting are rendered separately (night: moon-blue key, torch-warm fill, glowing fire materials).
Fights happen at night (GDD §3), so board structures use `_night`; the day castle view uses `_day`.

EEVEE gives the cel look with Freestyle outlines; `--engine cycles` is the fallback (no GPU or no display).

### 6: paint over

```
PY tools\art\paintover.py E:\AI\out\princess\blender\archer_tower\archer_tower_lv1_night.png archer_tower_lv1_night "stone archer tower, red wooden roof, blue banner, night, moonlight, torchlight" --denoise 0.3 --n 4
```

- Denoise 0.25 to 0.4 keeps Blender's shape and adds the painting. Above about 0.5 it redraws the building.
- The render's alpha is put back on the result, so the outline and anchor stay exact.
- Use the same seed for every state of one model so the painting style matches across states.
- If the raw cel render already fits the scene, ship it without paintover.

### 7: ship

```
PY tools\art\promote.py E:\AI\out\princess\paintover\archer_tower_lv1_night\archer_tower_lv1_night_4401.png art\structures\archer_tower\lv1_night.png
```

Copy `archer_tower.sprite.json` to `art/structures/archer_tower/` too (it is data, not an image).

## Budgets and rules

- Sprites, not 3D in game: no triangle budget. Keep models readable at 96 px/m: chunky shapes, few small parts.
- Palette from `castlelib.PALETTE`; gold only as trim; the crown's blue on the player's banners. Enemy siege
  props use `banner_red` and darker stone.
- Footprints: a tower on one hex (radius at most 0.42 hex across flats), the gate spans 3 hexes. The board is
  the contract: change `HEX` and `GATE_HEXES` in `castlelib.py` only with the board code.
- Damage states read at a glance: missing merlons, torn banner, rubble, scorch; broken = stump and rubble.

## Example

![Archer tower: broken, damaged, lv1, lv2, each by day and by night](img/archer_tower_states.jpg)

`archer_tower_build.py` builds four states (lv1, lv2, damaged, broken) in about one second; rendering all eight
sprites takes about a minute with EEVEE. It was test-rendered headless (Blender 5.3) while setting this up.
