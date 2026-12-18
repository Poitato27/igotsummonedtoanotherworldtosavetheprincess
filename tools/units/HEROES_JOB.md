# PC job: 3D-guided fight frames for the heroines (run 1: sera, maren, greta; run 2: elodie, astrid, kes, wren)

Same method as Isolde (PRs 76-78). One heavy job at a time: never run two ComfyUI/Blender jobs at once.
Repo clone E:\AI\work\units\repo:  git fetch origin claude/project-thread-7g4vjy && git checkout -B claude/project-thread-7g4vjy FETCH_HEAD
ComfyUI: if not running, start it with  cd E:\AI\ComfyUI && .venv\Scripts\python.exe main.py --listen 127.0.0.1 --port 8188
(start-comfy.bat fails from Git Bash). PY = E:\AI\ComfyUI\.venv\Scripts\python.exe, BL = E:\Blender\blender.exe
Refs: E:\AI\out\princess\look\r2_sprites\<unit>_full.png.  OUT = E:\AI\out\princess\heroes\<unit>

For each unit of the run:
1. PY tools\units\model.py apose tools\units\units\<unit>.json REF OUT --seeds 1,2,3,4
   Look at OUT\seeds\front_s*.png. Pick the cleanest: one figure, symmetric A-pose, both hands EMPTY and clear of the
   body, full figure head to feet, clearly an adult woman, matches the ref's face/hair/clothes. Copy it to OUT\front.png.
   If none is good, run more seeds (--seeds 5,6,7,8).
   PY tools\units\model.py apose tools\units\units\<unit>.json REF OUT --back-only
   Pick the back whose arms/legs match the front and that really shows her back (no face) -> OUT\back.png.
2. PY tools\units\model.py shape OUT     -> OUT\model.glb  (TRELLIS.2 shape only; never Pixal3D/Hunyuan).
   If a node name or input fails, fix model.py shape_graph against ComfyUI's comfy_extras/nodes_trellis2.py and
   E:\AI\ComfyUI\user\default\trellis2_api.json (template; its switch 316 must be TRUE = Trellis2), and commit the fix.
3. BL -b -P tools\units\fit.py -- tools\units\units\<unit>.json OUT\model.glb OUT\front.png OUT\back.png OUT\fitcheck --check
   Look at OUT\fitcheck\fit_check.png: red bones should run down the middle of arms, legs and spine. If the arms are
   off, try again with another front seed (and make a new model).
   BL -b -P tools\units\fit.py -- tools\units\units\<unit>.json OUT\model.glb OUT\front.png OUT\back.png OUT\guides3d
4. PY tools\units\paint.py OUT\guides3d REF OUT\paint --guides flat --methods i2i85 --seeds 1,2
   PY tools\units\check.py OUT\guides3d OUT\paint
5. Copy to the repo under staging\heroes\<unit>\ : front.png, back.png, fitcheck\fit_check.png, guides3d\ (all files),
   and paint\*.png cut-outs (NOT the *_full.png), plus paint\check.json and paint\check.jpg. Do not add model.glb
   (big); keep it on the PC.  Commit and push to the scratch branch claude/unit-results-heroes (not for merge), e.g.
   git checkout -B claude/unit-results-heroes && git add staging/heroes && git commit -m "heroes run N" && git push -u origin claude/unit-results-heroes
   Jorn's standing permission (16 Dec) covers pushing branches and PRs in this repo.
Report per unit: chosen A-pose seeds, shape time, fit check ok?, paint pass count from check.py, and anything odd.
