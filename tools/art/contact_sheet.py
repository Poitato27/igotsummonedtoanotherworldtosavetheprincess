r"""Contact sheet of a folder of candidates, to pick from in one look.

  <comfy python> tools/art/contact_sheet.py FOLDER [--out sheet.jpg] [--glob "*.png"] [--cols 4] [--tile 512]

Skips cut-outs and sidecars by default (--all to include cut-outs). Transparent images are shown on a checker
so cut-out edges are visible. File names are written on each tile.
"""
from __future__ import annotations

import argparse
from pathlib import Path


def main() -> None:
    from PIL import Image, ImageDraw
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("folder")
    ap.add_argument("--out")
    ap.add_argument("--glob", default="*.png")
    ap.add_argument("--cols", type=int, default=4)
    ap.add_argument("--tile", type=int, default=512, help="longest side of a tile in px")
    ap.add_argument("--all", action="store_true")
    o = ap.parse_args()
    folder = Path(o.folder)
    files = sorted(p for p in folder.glob(o.glob) if o.all or not p.stem.endswith(("_cutout", "_final")))
    if not files:
        raise SystemExit(f"no {o.glob} in {folder}")
    ims = [Image.open(p) for p in files]
    aspect = max(im.width / im.height for im in ims)
    tw = o.tile if aspect >= 1 else int(o.tile * aspect)
    th = int(tw / aspect)
    rows = (len(files) + o.cols - 1) // o.cols
    sheet = Image.new("RGB", (o.cols * tw, rows * (th + 20)), (24, 24, 28))
    d = ImageDraw.Draw(sheet)
    checker = Image.new("RGB", (tw, th), (200, 200, 200))
    cd = ImageDraw.Draw(checker)
    for y in range(0, th, 16):
        for x in range(0, tw, 16):
            if (x // 16 + y // 16) % 2:
                cd.rectangle([x, y, x + 15, y + 15], fill=(150, 150, 150))
    for i, (p, im) in enumerate(zip(files, ims)):
        x, y = (i % o.cols) * tw, (i // o.cols) * (th + 20)
        im.thumbnail((tw, th))
        tile = checker.copy() if im.mode == "RGBA" else Image.new("RGB", (tw, th), (24, 24, 28))
        tile.paste(im, ((tw - im.width) // 2, (th - im.height) // 2), im if im.mode == "RGBA" else None)
        sheet.paste(tile, (x, y))
        d.text((x + 6, y + th + 3), p.name, fill=(255, 220, 90))
    out = Path(o.out) if o.out else folder / "_sheet.jpg"
    sheet.save(out, quality=88)
    print(out)


if __name__ == "__main__":
    main()
