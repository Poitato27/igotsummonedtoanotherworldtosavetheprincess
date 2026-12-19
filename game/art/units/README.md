# Fight unit frames

One folder per unit (`<unit id>/`, same id as `data/units/<id>.tres` or the enemy body). Made with the 3D-guided
paint method in `tools/units/` (see `tools/units/HEROES_JOB.md`); never edit the pictures by hand, remake them.

Each folder has:

- `front_<pose>.png` and `back_<pose>.png`: the painted figure, cut out, 512x640, feet on the same pixel in every
  frame, so frames swap in place. `front` is seen from the front, `back` shows her back (use it when she attacks
  a target that is further up the board, so the back faces the enemy).
- `<frame>_n.png`: matching normal map (r = right, g = up, b = towards the camera) for lighting the sprite.
- `frames.json`:
  - `facings.<front|back>.<pose>`: `img`, `normal`, `hand` (pixel spot of the spell/weapon hand), `foot`
    (feet pixel), `flip` (false: every frame faces screen right; mirror the sprite for units facing left).
  - `fig_h`: figure height in pixels, head to feet, in the front idle frame (scale the sprite so this is the
    unit's on-board height, about 120 px).
  - `anim`: which poses play for `idle`, `attack` (in order: wind up, in-between, hit/release) and `hurt`.
    Pose names differ by weapon (sword: windup/swing/strike, spell: charge/mid/release, bow: raise/draw/release,
    crossbow: raise/aim/shoot), so read them from here.

## Stand-ins

Until a unit has its painted set, its folder holds stand-in frames from `tools/build/stand_in_units.py`:
`idle.png`, `strike.png`, `cast.png`, `hurt.png` on a 320x320 canvas, feet at (160, 296), figure 200 px tall
(recolored Isolde or Maren; `raider/` for every enemy). The board (`src/board/unit_art.gd`) reads `frames.json`
when a folder has one and falls back to the stand-ins otherwise.

`wolf/`, `boar/` and `bear/` (night 0's wild animals) hold stand-in sets in the painted-set layout (`frames.json`,
`front_<pose>.png`, 512x640, feet at (256, 431)), drawn by `tools/build/stand_in_animals.py`. Replace them with
painted sets when those are made; the other enemies still use `raider/`.

## Talk plates (heroines)

`plate.png` is a waist-up picture in the same gouache style as the fight frames (848x1232, transparent cut-out). It's used on the day screen, in Hang Out and in heart scenes. `plate_<face>.png` is the same picture with only the face changed: smile, laugh, shy, sad, angry and surprised. To make them, run `tools/units/plate.py` (full body from the fight frame) and then `tools/units/plate_crop.py` (crop at the hips and repaint). Mouth shapes for talking come from the puppet tools.

The game reads them through `src/ui/talk_plate.gd`: the plate on the day screen's wall, in Hang Out and heart scenes and on the Start a run card, and a face from it for every round portrait (`FACE_CROPS` there holds where each heroine's face sits on her plate; a new heroine without an entry gets the middle of the top of the picture). A missing face file falls back to `plate.png`; a unit without `plate.png` uses `bust.png` for its portrait.
