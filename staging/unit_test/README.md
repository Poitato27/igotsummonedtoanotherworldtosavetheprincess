# Unit test: 3D-guided painted poses (18 Dec 2026)

Test of the research room's pick: a hidden 3D mannequin fixes pose, body and prop; klein paints the character over it.
Nothing here goes into the game yet.

1. Guides (any machine with Blender or `pip install bpy`):
   `blender -b -P tools/units/guide.py -- tools/units/units/court_mage.json staging/unit_test/court_mage/guides`
2. Paint (dev PC, ComfyUI running; waits if ComfyUI is busy):
   `E:\AI\ComfyUI\.venv\Scripts\python.exe tools\units\paint.py staging\unit_test\court_mage\guides REF.png E:\AI\out\princess\unit_test\court_mage`
   REF = Maren's approved picture (E:\AI\out\princess\look\r2_sprites\maren_full.png if it exists, else
   staging/unit_test/court_mage/ref_17dec_small.png).
3. Check: `python tools/units/check.py staging/unit_test/court_mage/guides <paint dir>` -> check.json + check.jpg.

`old_17dec/` holds the 17 Dec klein poses (idle, windup, cast, hurt) for the side-by-side.

## Result (18 Dec)

- Round 1, klein with guide + character picture: 0/48 kept the pose (copied the character picture's pose).
- Round 2-3: start from the flat guide picture (image-to-image, denoise 0.85) keeps pose and gives back views.
  Shaded guide stays a glossy mannequin; text-only ignores the pose; a second detail pass changes little.
- Final: `paint.py ... --guides flat --methods i2i85 --seeds 1,2,3`: 22/24 pass. Frames picked with
  `prep.py guides paint_final guided --prefer-seed 1 --force front_release=2`.
- Godot clips: `set=old_17dec` (17 Dec poses) vs `set=guided`; board.jpg = clean board (klein, figures removed).
