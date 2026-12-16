r"""Batch 1: provisional LoRA datasets for the 8 romance options (characters.md step 2). Unreviewed.

  PY staging\batch1_lora.py [id ...]

PICKS are Claude's provisional design picks from the batch 1 concept sheets, NOT Jorn's. If Jorn picks another
seed, change it here and rerun that id: each dataset is about 30 klein edits (~3 min).
Output: E:\AI\out\princess\edit\<id>_<seed>\<entry>_<seed>.png
"""
from __future__ import annotations

import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = Path(r"E:\AI\out\princess\character_concept")
LOG = Path(r"E:\AI\out\princess\_batch1.log")

PICKS: dict[str, int] = {
    # id: seed of the picked character_concept image
    "knight_commander": 700003,   # Jorn's pick (16 Dec)
    "court_mage": 701010,
    "merc_captain": 702003,
    "royal_physician": 703002,
    "flame_spellblade": 704004,
    "gate_warden": 705003,
    "wildfire_scout": 706009,
    "winter_duchess": 707003,     # Jorn's pick (16 Dec)
}


def main() -> None:
    want = set(sys.argv[1:]) or set(PICKS)
    with open(LOG, "a", encoding="utf-8") as log:
        for cid, seed in PICKS.items():
            if cid not in want:
                continue
            src = SRC / cid / f"{cid}_{seed}.png"
            t0 = time.time()
            cmd = [sys.executable, str(ROOT / "tools/art/edit.py"), str(src), "lora_dataset", "--n", "3", "--seed", "77000"]
            r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
            msg = f"{time.strftime('%H:%M:%S')} lora_dataset {cid} from {src.name} rc={r.returncode} {time.time() - t0:.0f}s"
            print(msg, flush=True)
            log.write(msg + "\n")
            if r.returncode:
                log.write(r.stdout[-1500:] + r.stderr[-1500:] + "\n")
            log.flush()


if __name__ == "__main__":
    main()


