r"""Portraits (portrait recipe: 832x1216, 1.5x hires, BiRefNet cut-out) for the 20 normal units, from the same
roster subject tags as their concepts (GDD §9: units are a fixed seed + fixed tags, no LoRA). Unreviewed.

  PY staging\portraits_units.py [unit_id ...]
"""
from __future__ import annotations

import csv
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(Path(__file__).parent))
from batch1_roster import ROSTER, subject  # noqa: E402

LOG = Path(r"E:\AI\out\princess\_batch1.log")


def main() -> None:
    want = set(sys.argv[1:])
    rows = [r for r in csv.DictReader(open(ROSTER, encoding="utf-8-sig")) if r["kind"] == "normal"]
    with open(LOG, "a", encoding="utf-8") as log:
        for i, row in enumerate(rows):
            if want and row["id"] not in want:
                continue
            seed = 900000 + i * 1000
            t0 = time.time()
            r = subprocess.run([sys.executable, str(ROOT / "tools/art/gen.py"), "portrait", row["id"], subject(row) + ", confident pose",
                                "--n", "4", "--seed", str(seed), "--note", f"round 2 portrait {row['name']}, unreviewed"],
                               cwd=ROOT, capture_output=True, text=True)
            msg = f"{time.strftime('%H:%M:%S')} portrait {row['id']} seed={seed} rc={r.returncode} {time.time() - t0:.0f}s"
            print(msg, flush=True)
            log.write(msg + "\n")
            if r.returncode:
                log.write(r.stdout[-1500:] + r.stderr[-1500:] + "\n")
            log.flush()


if __name__ == "__main__":
    main()
