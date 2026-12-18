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
  one building would repaint everything a bit differently. The next step to test is painting **each piece on
  its own** (one picture per building from the same camera, then placed on the painted ground). Then a moved
  or new building only repaints itself, and its spot comes from the screen map.

Pictures: project folder `castle_kit/test/` (renders, plan) and `castle_kit/test/paint/` (paint sheets).
