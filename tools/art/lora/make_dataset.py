r"""Builds a companion LoRA dataset folder from reviewed images: copies them, writes one caption .txt per image,
and writes the AI Toolkit config for the run. See docs/pipelines/characters.md for the whole method.

  <comfy python> tools/art/lora/make_dataset.py COMPANION TRIGGER IMAGES... [--class "1girl, mature female"]
                 [--out <paths.out>/lora/COMPANION] [--tags-file tags.csv]

  COMPANION  slug, e.g. knight_commander (the LoRA file becomes knight_commander.safetensors)
  TRIGGER    a unique made-up token, e.g. kncmdr_v1. Put it in every companion/cg prompt with the LoRA.
  IMAGES     20 to 30 reviewed images of her (folders are expanded): the approved design sheet plus the
             edit.py lora_dataset set. Varied pose, angle, framing and light; the same face, hair and body.

Captions are: TRIGGER, the class tags, then that image's own tags. Tags come from --tags-file (CSV
filename,tags) or from the image's provenance (its subject/instruction). Keep only tags for what VARIES between
images (pose, view, framing, background, expression, clothing when it changes); leave out what defines her
(hair colour, eye colour, face, body) so the trigger learns those. Check and fix every .txt by hand.
"""
from __future__ import annotations

import argparse
import csv
import shutil
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from common.config import ROOT, out_dir  # noqa: E402
from common.provenance import sidecar  # noqa: E402

TEMPLATE: Path = ROOT / "tools" / "art" / "lora" / "ai_toolkit_illustrious.yaml"
EXT = {".png", ".jpg", ".jpeg", ".webp"}


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("companion")
    ap.add_argument("trigger")
    ap.add_argument("images", nargs="+")
    ap.add_argument("--class", dest="cls", default="1girl, solo, adult, mature female")
    ap.add_argument("--out")
    ap.add_argument("--tags-file")
    o = ap.parse_args()
    files: list[Path] = []
    for s in o.images:
        p = Path(s)
        files += sorted(q for q in p.iterdir() if q.suffix.lower() in EXT and not q.stem.endswith("_cutout")) if p.is_dir() else [p]
    if not 15 <= len(files) <= 40:
        print(f"warning: {len(files)} images; 20 to 30 varied images is the target")
    tags: dict[str, str] = {}
    if o.tags_file:
        with open(o.tags_file, newline="", encoding="utf-8") as f:
            for row in csv.reader(f):
                if len(row) >= 2:
                    tags[row[0]] = row[1]
    dest = Path(o.out) if o.out else out_dir("lora", o.companion)
    img_dir = dest / "images"
    img_dir.mkdir(parents=True, exist_ok=True)
    for i, src in enumerate(files):
        name = f"{o.companion}_{i:03d}{src.suffix.lower()}"
        shutil.copy2(src, img_dir / name)
        own = tags.get(src.name)
        if own is None:
            prov = sidecar(src) or {}
            own = prov.get("entry", "").replace("_", " ") or prov.get("subject", "")
        caption = ", ".join(x for x in (o.trigger, o.cls, own) if x)
        (img_dir / name).with_suffix(".txt").write_text(caption + "\n", encoding="utf-8")
    cfg = TEMPLATE.read_text(encoding="utf-8")
    cfg = cfg.replace("{NAME}", o.companion).replace("{DATASET}", str(img_dir).replace("\\", "/")) \
             .replace("{OUT}", str(dest / "output").replace("\\", "/")).replace("{TRIGGER}", o.trigger)
    (dest / "train.yaml").write_text(cfg, encoding="utf-8")
    print(f"{len(files)} images and captions in {img_dir}\nconfig: {dest / 'train.yaml'}\n"
          f"next: check every caption, then run AI Toolkit with that config (characters.md).")


if __name__ == "__main__":
    main()
