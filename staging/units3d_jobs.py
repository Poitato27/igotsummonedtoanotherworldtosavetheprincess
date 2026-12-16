r"""3D unit models, steps 2 and 3 of docs/pipelines/unit-models.md: concept -> klein studio A-pose shot -> TRELLIS.2.

  PY staging\units3d_jobs.py [unit_id ...]

Source per unit: the design pick (romance options: staging/batch1_lora.py PICKS) or, for a normal unit, its first
concept seed. Output:
  E:\AI\out\princess\edit\<source stem>\apose_<seed>.png      studio shot (klein)
  E:\AI\out\princess\template3d\<unit_id>\<unit_id>.glb      TRELLIS.2 mesh (reference, unrigged)
Step 4 onward (cleanup, rig, animations, export) is staging/units3d_build.py in Blender.
"""
from __future__ import annotations

import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = Path(r"E:\AI\out\princess")
LOG = OUT / "_batch1.log"
sys.path.insert(0, str(Path(__file__).parent))
from batch1_lora import PICKS  # noqa: E402

APOSE = ("Show this exact same adult woman as a full body character model reference for 3D: standing straight in a relaxed "
         "A-pose, arms held slightly away from the body, legs slightly apart, front view turned a little to the left, "
         "holding her weapon at her side, flat even soft studio lighting, no cast shadows, plain mid grey background, "
         "whole body visible from head to feet with margin. Keep the exact same face, hair, outfit, colours, weapon and "
         "adult proportions.")
SEED = 91000


def source(uid: str) -> Path:
    if uid in PICKS:
        return OUT / "character_concept" / uid / f"{uid}_{PICKS[uid]}.png"
    pngs = sorted(p for p in (OUT / "character_concept" / uid).glob(f"{uid}_*.png") if p.stem.split("_")[-1].isdigit())
    return pngs[0]


def run(cmd: list[str], label: str, log) -> bool:
    t0 = time.time()
    r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    msg = f"{time.strftime('%H:%M:%S')} {label} rc={r.returncode} {time.time() - t0:.0f}s"
    print(msg, flush=True)
    log.write(msg + "\n")
    if r.returncode:
        log.write(r.stdout[-1500:] + r.stderr[-1500:] + "\n")
    log.flush()
    return r.returncode == 0


def main() -> None:
    ids = sys.argv[1:] or list(PICKS)
    with open(LOG, "a", encoding="utf-8") as log:
        for uid in ids:
            src = source(uid)
            shot = OUT / "edit" / src.stem / f"apose_{SEED}.png"
            if not shot.exists():
                apose = APOSE
                if uid in {"flame_squire", "ember_archer", "royal_champion", "elven_blademaster"}:
                    apose = APOSE.replace("adult woman", "adult man")
                if not run([sys.executable, str(ROOT / "tools/art/edit.py"), str(src), "--text", apose, "--name", "apose",
                            "--seed", str(SEED), "--n", "1"], f"apose {uid}", log):
                    continue
            run([sys.executable, str(ROOT / "tools/art/template3d.py"), str(shot), uid, "--faces", "60000", "--tex", "2048"],
                f"trellis {uid}", log)


if __name__ == "__main__":
    main()
