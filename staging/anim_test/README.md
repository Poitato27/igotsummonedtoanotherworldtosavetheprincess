# Fight animation test (17 Dec 2026)

Throwaway test of "pose + puppet + juice" for 2D painted units. Nothing here goes into the game.

1. Poses (needs ComfyUI): `E:\AI\ComfyUI\.venv\Scripts\python.exe staging/anim_test/make_poses.py`
   klein edit of the round 2 sprites, 3 poses x 4 seeds, birefnet cutout, small copies in `frames/`.
2. Pick one seed per pose in `frames/picks.json`.
3. Record (Godot 4.8): from `godot/`
   `godot --path . --write-movie out_juice.avi --fixed-fps 30 -- mode=juice` (and `mode=plain`).

`godot/unit.gdshader` does the idle (breathing + sway, no layer split yet), outline, white flash and dissolve.
`godot/main.gd` is the scripted 10 s fight: hops, windup, lunge, smear, sparks, fireball, hit stop on the crit,
screen shake, damage numbers, death dissolve with embers.
