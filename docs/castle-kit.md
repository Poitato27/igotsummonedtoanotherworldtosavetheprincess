# Castle kit: the whole castle built in Blender, piece by piece

The castle is made from a kit of pieces on a grid. Every wall, tower, gate and building is its own piece, so
you can move, swap or add one later and the castle stays in line: roads meet doors, walls meet towers, and a
check tells you when something doesn't fit.

This is a **test** (18 Dec 2026). It proves the loop works; the look of the pieces is still simple.

## How it works

```
layout file (TOML)  ->  check.py  ->  build.py (Blender)  ->  render  ->  paint.py (ComfyUI)  ->  painted picture
   where each piece      doors on      one object per          from the      keeps every piece
   stands                roads, walls  piece, .blend file,     day screen    in place, adds the
                         closed        screen map              camera        painted look
```

- **The grid.** One cell is 4 m. `x` goes right, `y` goes up (away from the camera).
- **Pieces** (`tools/castle/pieces.py`): each has a size in cells and *sockets*: a door, a wall end, or a gate.
  Every piece is drawn with its front (door) facing the camera; `turn` turns it in steps of 90 degrees.
- **A layout** (`castle/layouts/*.toml`) says which piece stands where. A `[[run]]` lays a straight line of
  walls or road, but each cell still becomes its own piece (`wall_x3_y1`), so any single wall can move later.
- **The check** (`tools/castle/check.py`) needs no Blender. It finds: pieces that overlap or stick out, doors
  that don't open onto a road, wall ends that hit a gap or a house, and roads that don't lead to a gate. It
  also draws a top-down plan with the problems circled. GitHub runs it on every layout (`castle.yml`).
- **The build** (`tools/castle/build.py`) makes `castle.blend` (one object per piece, named by its id, a
  collection per kind, an arrow empty on every door and wall end) and renders it from the day screen cameras.
- **The screen map** (`map_<camera>.json`) says where every building and door lands on screen, in pixels.
  The game can use it for click areas, so a building plot on the painted picture is clickable in the right spot.
- **The paint** (`tools/castle/paint.py`) paints over the render in ComfyUI so it gets the game's painted look.

## Commands

Check a layout (any Python 3.11+, Pillow only for `--plan`):

```
python tools/castle/check.py castle/layouts/test.toml --plan plan.png
```

Build and render (Blender 4.2 or newer, about 1 minute on the CPU):

```
blender -b --factory-startup -P tools/castle/build.py -- castle/layouts/test.toml --out E:\AI\out\castle\test
```

Options: `--cams iso,front` (which cameras), `--samples 48`, `--size 1600x900`, `--no-render` (only the .blend
and the screen maps). The same script also runs with the `bpy` Python module (`pip install bpy`), which is how
the cloud builds it.

Paint over the render (ComfyUI running on the PC):

```
E:\AI\ComfyUI\.venv\Scripts\python.exe tools\castle\paint.py E:\AI\out\castle\test\render_iso.png --sheet
```

Options: `--mode klein,zimg`, `--seeds 1,2`, `--denoise 0.45,0.6` (Z-Image only: how much it may change),
`--style picture.png` (klein copies the painting style of that picture).

## Paint each piece on its own (the way to keep the look when the castle changes)

Painting the whole picture never comes out the same twice. So we paint the **kit**, not the castle: each kind of
piece once, then put the castle together from the painted pieces. The camera is orthographic, so every copy of
a piece with the same turn looks the same on screen, and one painting fits all of them.

```
blender -b --factory-startup -P tools/castle/layers.py -- castle/layouts/test.toml --out E:\AI\out\castle\layers_iso
E:\AI\ComfyUI\.venv\Scripts\python.exe tools\castle\paint_pieces.py E:\AI\out\castle\layers_iso --compose
python tools/castle/compose.py E:\AI\out\castle\layers_iso --paint --layout castle/layouts/test_moved.toml
```

1. `layers.py` (Blender, about 1 to 2 minutes) renders the bare ground, then each kind of piece alone at a big
   size (a "sprite", e.g. `bank_t2` = bank, turned twice), plus that piece's shadow on the ground.
2. `paint_pieces.py` (ComfyUI, about 4 minutes for the test castle) paints the ground and every sprite in the
   storybook style Jorn picked, then cuts each one out with the render's own outline, so it keeps its exact
   shape. Walls and towers get 3 versions each, so long walls don't show one repeating picture.
3. `compose.py` (a second, no Blender) lays the ground, the shadows, then the pieces from back to front.

**Moving a building:** change its `at` in the layout file and run `compose.py --paint --layout <file>`. The
building and its shadow move; nothing else changes and nothing is repainted. A new kind of piece, or a piece
at a turn that was never rendered, needs `layers.py` and `paint_pieces.py --only <its key>` once.

## Move a piece

Change its `at` (or `turn`) in the layout file, run the check, then build again. The build makes the .blend
from scratch every time, so **change the layout, not the .blend**. Example: moving the bank one cell down,
onto the wall, gives:

```
test: 135 pieces, 6 problem(s):
  - wall_x11_y1 overlaps bank at (11, 1)
  - bank: door at (11, 2) opens onto nothing, not a road
  - wall_x11_y1: wall end at (11, 1) meets bank
  ...
```

## Add a piece

1. `tools/castle/pieces.py`: a line in `PIECES` with its size in cells and its sockets.
2. `tools/castle/kit.py`: a function with the piece's name that draws it (boxes, cylinders, roofs) around the
   centre of its footprint, front toward -y.
3. `tools/castle/check.py`: a colour in `COLOURS` for the plan.

Pieces can have a `state` in the layout (`state = "building"` puts scaffolding on a plot). Upgrade stages of a
building can work the same way.

## What we took from Flagship

Flagship (`E:\GodotGames\Flagship`, `docs/art-pipeline.md`) built every model with a Blender script. What we
use here, and what we left out:

| Flagship did | Here |
|---|---|
| One build script per model writes its `.blend`; running it again overwrites hand edits | Same: the layout file is the truth, `castle.blend` is made from it every time |
| A shared helper library (`shiplib.py`) for shapes | `kit.py`: box, cylinder, cone, gable and pyramid roofs, battlements, windows |
| The home base was cut into pieces, each in its socket's frame, with named nodes the game reads (`district_<id>`) | Each piece in its own grid frame; doors and wall ends are named empties (`keep.door0`) |
| Few materials per model (5) | One shared palette of 16 plain colours for the whole kit |
| A "contract with the game": sizes, node names, budgets written down | The grid (4 m), the sockets, the screen map file |
| Fixed-camera render tools and pages where Jorn picks | Fixed day screen cameras; renders and paint sheets to pick from |
| Concept art, then klein studio shot, then a TRELLIS.2 3D template beside the build | Skipped for this test: the day screen concept art is the guide. Worth using once we model real buildings |
| Baking textures and exporting GLB to Godot | Not needed yet: the day screen uses the painted picture. Export comes when a piece is used in 3D |

## Cameras

Both are orthographic (a cell is the same size everywhere on screen, which makes clicking easy):

- `iso`: turned 45 degrees, looking down at 40 degrees, like the castle grounds mock.
- `front`: straight on, looking down at 55 degrees, gate at the bottom, keep at the top.

A layout can change them: `[camera.iso]` with `yaw`, `pitch` and `zoom` (1.0 fits the whole castle).

## Test results (18 Dec 2026)

- Build on Jorn's PC (Blender 4.5.3): works, about 40 s for both cameras. The cloud build (bpy 5.3) gives the
  same castle. Cycles now uses the graphics card when there is one.
- Paint, about 8 to 20 s per picture on the RTX 4080:
  - **klein** (no style picture): the nicest look, warm storybook watercolour. It keeps the layout, but it
    changes small things on its own: roof colours (the bank's gold roof turned red), extra pots and crates,
    and a paper border.
  - **zimg at 0.6**: keeps the walls, keep and gate in place, painted but duller. Small things can still
    drift (the well moved). At 0.45 it still looks like a grey render.
  - **klein with a style picture**: drifts too much (new walls and towers, buildings swapped). Not usable here.
- What this means: painting the **whole picture** at once never gives exactly the same castle twice, so moving
  one building would repaint everything a bit differently. Jorn picked painting **each piece on its own**
  (above), in the style of the first klein painting (`castle_kit/test/paint/render_iso_klein_s1.jpg`).
- Per-piece paint, rounds 1 and 2: the move test is clean (swapping the bank and a plot changes only those two
  spots, shadows go along). The ground, keep, houses and chapel look right. klein put roof tiles on every top
  (trees, tower tops, battlements, the gold roof) while the style words named roofs: those words now sit only on
  pieces that have roofs. Wall versions looked alike with only a new seed: each version now also gets its own
  small detail in the prompt.
- Round 3 (with those fixes): tower tops and battlements are stone, the bank roof is gold, trees are leafy.
  Left to do: trees keep the blockout's pointed cone shape (they read as bushes; the tree piece needs a rounder
  model), a strip of red tiles shows behind the bank's gold roof, and the three wall versions differ only a
  little. The whole-picture klein painting also had props (crates, pots, flowers) that sprites cut away: props
  should become small kit pieces of their own.
  Pictures: project folder `castle_kit/pieces/`.

Pictures: project folder `castle_kit/test/` (renders, plan) and `castle_kit/test/paint/` (paint sheets).

## The low yard view (Jorn, 18 Dec: render the castle grounds straight from Blender)

The castle grounds screen is now planned as a low view: the camera stands on the wall (the home screen) and
pans right, looking across the yard to the far corner and its two walls. Everything is rendered from the
Blender build, so the layout works with simple models now and each building gets nicer over time.

```
blender -b --factory-startup -P tools/castle/build.py -- castle/layouts/test.toml --cams yard --style painted
```

- `yard` camera: a normal (perspective) camera; move it with `[camera.yard] eye`, `look`, `lens` in the layout.
- `--style painted`: stone blocks, roof tiles and cobbles made by shader nodes, soft colour blotches, brighter
  light, a blue sky, brown ink outlines (Freestyle) on standing pieces, and hills with trees round the castle.
  About 15 s on Jorn's PC.
- Test on Jorn's PC: the raw painted render reads clearly but still looks like a 3D mockup. A light klein
  paint-over (`paint.py --mode klein --prompt "..."`) keeps every building in place and gives a bright, clean
  watercolour; Z-Image at 0.3 changes almost nothing, at 0.45 it starts adding things. Pictures:
  project folder `castle_kit/yard/`.
