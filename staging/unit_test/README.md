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
