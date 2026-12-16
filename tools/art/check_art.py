r"""Checks that every image in art/ was promoted: it has an entry in art/provenance.json with the same hash
and a passed review. Also lists entries whose file is gone. Exit code 1 on any problem (use it in CI or a
pre-commit hook). Standard library only: runs with any Python 3.11+.

  python tools/art/check_art.py
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from common.config import ROOT, rel  # noqa: E402
from common.provenance import load_shipped, sha256  # noqa: E402

# Images and 3D unit models (docs/pipelines/unit-models.md step 8: models are reviewed and promoted too).
IMAGE = {".png", ".jpg", ".jpeg", ".webp", ".glb"}
# Folders of art that is made in code or by hand and needs no generation record.
EXEMPT = ("art/shaders/", "art/fonts/", "art/ui/drawn/")


def main() -> int:
    shipped = load_shipped()
    bad: list[str] = []
    seen: set[str] = set()
    for p in sorted((ROOT / "art").rglob("*")):
        if p.suffix.lower() not in IMAGE or not p.is_file():
            continue
        r = rel(p)
        if r.startswith(EXEMPT):
            continue
        seen.add(r)
        e = shipped.get(r)
        if e is None:
            bad.append(f"{r}: not promoted (no provenance entry); use tools/art/promote.py")
        elif e.get("sha256") != sha256(p):
            bad.append(f"{r}: changed since it was promoted; promote the new version")
        elif not e.get("review", {}).get("passed"):
            bad.append(f"{r}: no passed review")
    for r in shipped:
        if r not in seen and not r.startswith(EXEMPT):
            bad.append(f"{r}: in provenance.json but the file is gone")
    for b in bad:
        print(b)
    print(f"{len(seen)} images, {len(bad)} problems")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
