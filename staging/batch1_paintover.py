r"""Batch 1: paint over every Blender sprite render (concept-to-blender step 6). Unreviewed.

  PY staging\batch1_paintover.py [building ...]

One fixed seed per building so all its states get the same painting. Denoise 0.3.
"""
from __future__ import annotations

import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = Path(r"E:\AI\out\princess\blender")
LOG = Path(r"E:\AI\out\princess\_batch1.log")
SUBJECT = {
    "archer_tower": "round stone archer tower, red conical roof, blue banner, arrow slits",
    "gatehouse": "castle gatehouse, two round stone towers, wooden gate, portcullis, blue banners",
    "treasury": "small stone treasury house, red tiled roof, gold coin sign, iron-bound door",
    "barracks": "timber framed barracks hall, stone base, red tiled roof, weapon rack, training dummy",
    "chapel": "small stone chapel, red tiled roof, slate bell tower, stained glass rose window",
    "market": "castle market stalls, striped awnings, wooden counters, crates and barrels",
}
SEED = {name: 600000 + i * 1000 for i, name in enumerate(SUBJECT)}


def main() -> None:
    with open(LOG, "a", encoding="utf-8") as log:
        want = set(sys.argv[1:])
        for name, subject in SUBJECT.items():
            if want and name not in want:
                continue
            for png in sorted((SRC / name).glob(f"{name}_*.png")):
                light = "night, moonlight, torchlight" if png.stem.endswith("_night") else "daytime, sunlight"
                state = png.stem[len(name) + 1:]
                if state.startswith("plot"):
                    subj = "building plot, stone foundation, wooden scaffold, planks and stones"
                elif state.startswith("damaged"):
                    subj = subject + ", battle damage, cracked stone, rubble"
                elif state.startswith("broken"):
                    subj = subject + ", ruined, collapsed, rubble, smoke"
                else:
                    subj = subject
                t0 = time.time()
                cmd = [sys.executable, str(ROOT / "tools/art/paintover.py"), str(png), png.stem, f"{subj}, {light}",
                       "--denoise", "0.3", "--n", "2", "--seed", str(SEED[name])]
                r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
                msg = f"{time.strftime('%H:%M:%S')} paintover {png.stem} rc={r.returncode} {time.time() - t0:.0f}s"
                print(msg, flush=True)
                log.write(msg + "\n")
                if r.returncode:
                    log.write(r.stdout[-1500:] + r.stderr[-1500:] + "\n")
                log.flush()


if __name__ == "__main__":
    main()

