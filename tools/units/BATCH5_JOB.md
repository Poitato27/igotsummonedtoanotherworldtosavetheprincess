# PC job batch 5: the 12 other player units, plus Kes, Sera and Isolde fixes (review round 1, R1-ART-A1 / A16)

Same steps as tools/units/HEROES_JOB.md, one heavy job at a time. Pull main first (new props: flamesword,
hammer, tower_shield; wider longsword). OUT = E:\AI\out\princess\units\<unit>. Results go to the scratch branch
claude/unit-results-heroes under staging/units/<unit>/ (same files as before, no *_full.png, no model.glb).
Push after each unit so the cloud can pick and prep early.

1. New units (no ref picture yet): first make one with
   PY tools\units\model.py design tools\units\units\<unit>.json E:\AI\out\princess\look\r2_sprites\isolde_full.png OUT
   (heroine gouache style ref, NOT the raider one) and pick the best design as OUT\ref.png. Then apose, shape, fit,
   paint (flat i2i85, seeds 1,2), check. Units: tilly, tobin, hilde, nell, lira (1 cost), thalia, dario, magda
   (2 cost), agnes (3), zara, roland (4), celeste (5). Tobin, Dario and Roland are men; all are grown adults.
2. Kes: now an archer with a longbow (units/kes.json changed). Reuse her model.glb, front.png and back.png;
   re-run fit.py into OUT\guides3d_bow, then paint.
3. Sera: flame sword at a sword's length (prop flamesword). Re-run fit.py on her model into guides3d_v4, then paint.
4. Isolde: wider blade with a point. Re-run fit.py with units/isolde_bare.json on her model into guides3d_v2,
   then paint.
5. Astrid: now a front-line knight with an ice sword (units/astrid.json changed). Her A-pose had empty hands, so
   reuse model.glb, front.png and back.png; re-run fit.py into guides3d_sword, then paint.
6. Redo if batch 4 used the old files: vex (two knives now, melee poses) and brute_thrower (throws a rock).
   Fit and paint again with the new unit files; their A-poses and models can stay if the hands are empty.
