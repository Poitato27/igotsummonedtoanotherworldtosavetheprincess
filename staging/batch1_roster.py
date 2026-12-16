r"""Batch 1 concepts for all 28 units, from the writing roster (writing/roster.csv, PR 1; copy in
staging/roster_from_pr1.csv). Replaces the working roster in batch1_jobs.py. Unreviewed.

  PY staging\batch1_roster.py [id ...]

Subject = "mature female|male" (the gen.py guard needs it) + "elf, pointed ears" for Elven units + the roster's
`look`, with "gold crown" on the tabard dropped (any "crown" in the prompt put a crown on her head).
Romance options get 12 images, normal units 6. Fixed seeds.
"""
from __future__ import annotations

import csv
import re
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ROSTER = Path(__file__).with_name("roster_from_pr1.csv")
LOG = Path(r"E:\AI\out\princess\_batch1.log")


def subject(row: dict[str, str]) -> str:
    look = row["look"]
    look = re.sub(r"^(adult|mature) (elf )?(woman|man|female|male),?\s*", "", look)
    look = look.replace("blue tabard with gold crown", "plain blue tabard with gold trim")
    sex = "mature female" if row["gender"] == "f" else "mature male"
    elf = "elf, pointed ears, " if row["origin"] == "Elven" else ""
    return f"{sex}, {row['age']} years old, {elf}{row['title'].lower()}, {look}"


def main() -> None:
    want = set(sys.argv[1:])
    rows = list(csv.DictReader(open(ROSTER, encoding="utf-8-sig")))
    rows.sort(key=lambda r: (r["kind"] != "romance", int(r["romance_no"] or 99)))
    with open(LOG, "a", encoding="utf-8") as log:
        for i, row in enumerate(rows):
            if want and row["id"] not in want:
                continue
            n = 12 if row["kind"] == "romance" else 6
            seed = 700000 + i * 1000
            t0 = time.time()
            cmd = [sys.executable, str(ROOT / "tools/art/gen.py"), "character_concept", row["id"], subject(row),
                   "--n", str(n), "--seed", str(seed), "--note", f"batch1 roster {row['name']}, unreviewed"]
            r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
            msg = f"{time.strftime('%H:%M:%S')} roster {row['id']} n={n} seed={seed} rc={r.returncode} {time.time() - t0:.0f}s"
            print(msg, flush=True)
            log.write(msg + "\n")
            if r.returncode:
                log.write(r.stdout[-1500:] + r.stderr[-1500:] + "\n")
            log.flush()


if __name__ == "__main__":
    main()

