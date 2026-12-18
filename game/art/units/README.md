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
