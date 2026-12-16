r"""Ship a picked candidate: copy it into art/, after the hand review, with its provenance.

  <comfy python> tools/art/promote.py CANDIDATE.png art/units/knight_portrait.png [--by Jorn] [--yes] [--resize 1280x]

Asks the review questions below (GDD §7 and §9) and refuses unless every answer is yes. --yes answers them for
you: only use it for images you have already reviewed. Writes art/provenance.json (path -> file hash, the
candidate's full provenance, reviewer, date), which check_art.py checks. A Blender render or any file
without a sidecar can be promoted too: its provenance then says "manual" and needs --source "how it was made".

--resize WxH or Wx (keep aspect): downscale with Lanczos on the way in (e.g. a board sprite from a portrait cut-out).
"""
from __future__ import annotations

import argparse
import shutil
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from common.config import ROOT, rel  # noqa: E402
from common.provenance import load_shipped, now, save_shipped, sha256, sidecar  # noqa: E402

REVIEW = [
    "Every person in it clearly reads as an adult (face, proportions, body, clothing)?",
    "No child-coded items or settings (school uniform, toys, nursery, etc.)?",
    "Not explicit, and nothing the content rules ban (GDD §7: no coercion, captivity, monsters, real people)?",
    "No real person's likeness, logo, signature or watermark?",
    "Hands, eyes and anatomy have no visible errors at the size the game shows it?",
    "Matches the house style and palette of the art already in the game?",
]


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("candidate")
    ap.add_argument("target", help="path inside art/ (repo-relative)")
    ap.add_argument("--by", default="Jorn")
    ap.add_argument("--yes", action="store_true", help="I already reviewed it against every question")
    ap.add_argument("--source", help="how a file without a sidecar was made (Blender file and script, hand edit, ...)")
    ap.add_argument("--resize")
    ap.add_argument("--force", action="store_true", help="overwrite an existing target")
    o = ap.parse_args()
    src = Path(o.candidate).resolve()
    dst = (ROOT / o.target).resolve()
    if not str(dst).startswith(str((ROOT / "art").resolve())):
        raise SystemExit("target must be inside art/")
    if dst.exists() and not o.force:
        raise SystemExit(f"{rel(dst)} exists; add --force to replace it (its old provenance entry is replaced too)")
    prov = sidecar(src)
    if prov is None and not o.source:
        raise SystemExit("no provenance sidecar for this file: say how it was made with --source")
    answers: list[str] = []
    for q in REVIEW:
        if o.yes:
            answers.append(q)
            continue
        a = input(f"{q} [y/N] ").strip().lower()
        if a not in ("y", "yes"):
            raise SystemExit("Not promoted. Fix or regenerate the image, then promote again.")
        answers.append(q)
    dst.parent.mkdir(parents=True, exist_ok=True)
    if o.resize:
        from PIL import Image
        im = Image.open(src)
        w_s, _, h_s = o.resize.lower().partition("x")
        w = int(w_s)
        h = int(h_s) if h_s else round(im.height * w / im.width)
        im.resize((w, h), Image.LANCZOS).save(dst)
    else:
        shutil.copy2(src, dst)
    data = load_shipped()
    data[rel(dst)] = {
        "sha256": sha256(dst),
        "from": {"path": str(src), "sha256": sha256(src)},
        "resize": o.resize,
        "provenance": prov if prov else {"tool": "manual", "source": o.source},
        "review": {"by": o.by, "at": now(), "passed": answers},
    }
    save_shipped(data)
    print(f"promoted {rel(dst)}")


if __name__ == "__main__":
    main()
