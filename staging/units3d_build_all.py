r"""Builds every unit with a TRELLIS mesh into a rigged, animated .glb (Blender), checks it with the game's
checker, and copies passing files to staging/units3d/<id>/<id>.glb (unreviewed; move to art/units3d/ after review).

  PY staging\units3d_build_all.py [unit_id ...]
"""
from __future__ import annotations

import shutil
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = Path(r"E:\AI\out\princess")
BLENDER = r"E:\Blender\blender.exe"
GODOT = r"E:\Godot\godot.cmd"
ROMANCE = {"knight_commander", "court_mage", "merc_captain", "royal_physician", "flame_spellblade", "gate_warden",
           "wildfire_scout", "winter_duchess"}
MALE = {"flame_squire", "ember_archer", "royal_champion", "elven_blademaster"}
LOG = OUT / "_batch1.log"


def main() -> None:
    ids = sys.argv[1:] or sorted(p.name for p in (OUT / "template3d").iterdir() if (p / f"{p.name}.glb").exists())
    with open(LOG, "a", encoding="utf-8") as log:
        for uid in ids:
            src = OUT / "template3d" / uid / f"{uid}.glb"
            if not src.exists():
                continue
            kind = "romance" if uid in ROMANCE else "unit"
            height = "1.82" if uid in MALE else ("1.75" if kind == "romance" else "1.72")
            t0 = time.time()
            subprocess.run([BLENDER, "-b", "--factory-startup", "-P", str(ROOT / "tools/blender/build/unit_model_build.py"), "--",
                            "--glb", str(src), "--id", uid, "--kind", kind, "--height", height,
                            "--preview", str(OUT / "units3d" / "_preview")], capture_output=True, text=True)
            glb = OUT / "units3d" / uid / f"{uid}.glb"
            chk = subprocess.run(["cmd", "/c", GODOT, "--headless", "--path", str(ROOT), "-s", "tools/art/check_unit_model.gd", "--",
                                  glb.as_posix(), f"kind={kind}"], capture_output=True, text=True, cwd=ROOT)
            lines = [ln for ln in chk.stdout.splitlines() if ln.startswith(("PASS", "FAIL", "E:/"))]
            ok = chk.returncode == 0
            if ok:
                dst = ROOT / "staging" / "units3d" / uid / f"{uid}.glb"
                dst.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(glb, dst)
            msg = f"{time.strftime('%H:%M:%S')} model {uid} {'PASS' if ok else 'FAIL'} {time.time() - t0:.0f}s | " + " | ".join(lines)
            print(msg, flush=True)
            log.write(msg + "\n")
            log.flush()


if __name__ == "__main__":
    main()
