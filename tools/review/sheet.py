#!/usr/bin/env python3
"""Review page: every shot of a shots.sh run on one HTML page, sizes side by side, before and after.

Flagship lesson: reviewers and Jorn judge one page of real game frames at Deck, 1080p and 4K, with the
build before next to it, and every note gets an item id (see docs/review/README.md).

    python3 tools/review/sheet.py review_out/shots/<name> [--before review_out/shots/<old>] [--out page.html]

Writes <shots folder>/index.html (or --out) with small JPEG copies next to it (thumbs/), so the page is light
enough to open on a phone or post as an artifact. Click a picture for the full-size PNG.
Needs Pillow (pip install pillow).
"""
from __future__ import annotations

import argparse
import html
import os
import sys
from pathlib import Path

from PIL import Image

SIZE_ORDER = ["deck", "1080", "4k"]
THUMB_W = 640


def shots(root: Path) -> dict[tuple[str, str], dict[str, Path]]:
    """(script, shot) -> {size: png}"""
    out: dict[tuple[str, str], dict[str, Path]] = {}
    if not root.is_dir():
        return out
    for size_dir in sorted(p for p in root.iterdir() if p.is_dir() and p.name != "thumbs"):
        for script_dir in sorted(p for p in size_dir.iterdir() if p.is_dir()):
            for png in sorted(script_dir.glob("*.png")):
                out.setdefault((script_dir.name, png.stem), {})[size_dir.name] = png
    return out


def size_key(s: str) -> tuple[int, str]:
    return (SIZE_ORDER.index(s) if s in SIZE_ORDER else len(SIZE_ORDER), s)


def thumb(png: Path, page_dir: Path, tag: str) -> str:
    rel = png.relative_to(png.parents[2])
    dst = page_dir / "thumbs" / tag / rel.with_suffix(".jpg")
    if not dst.exists() or dst.stat().st_mtime < png.stat().st_mtime:
        dst.parent.mkdir(parents=True, exist_ok=True)
        im = Image.open(png).convert("RGB")
        w, h = im.size
        if w > THUMB_W:
            im = im.resize((THUMB_W, round(h * THUMB_W / w)), Image.LANCZOS)
        im.save(dst, quality=82)
    return os.path.relpath(dst, page_dir).replace(os.sep, "/")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("after", type=Path, help="shots folder (review_out/shots/<name>)")
    ap.add_argument("--before", type=Path, help="older shots folder to compare with")
    ap.add_argument("--out", type=Path, help="page path (default <after>/index.html)")
    a = ap.parse_args()

    now = shots(a.after)
    if not now:
        print(f"no shots in {a.after}", file=sys.stderr)
        return 1
    old = shots(a.before) if a.before else {}
    page = a.out or a.after / "index.html"
    page_dir = page.parent
    page_dir.mkdir(parents=True, exist_ok=True)
    sizes = sorted({s for v in now.values() for s in v}, key=size_key)

    rows: list[str] = []
    n = 0
    last_script = ""
    for (script, shot), by_size in sorted(now.items()):
        if script != last_script:
            rows.append(f'<h2 id="{html.escape(script)}">{html.escape(script)}</h2>')
            last_script = script
        n += 1
        sid = f"{script}/{shot}"
        cells: list[str] = []
        for s in sizes:
            for tag, src in (("before", old.get((script, shot), {}).get(s)), ("after", by_size.get(s))):
                if tag == "before" and not old:
                    continue
                if src is None:
                    cells.append(f'<figure class="none"><figcaption>{s} {tag if old else ""}: none</figcaption></figure>')
                    continue
                t = thumb(src, page_dir, tag)
                full = os.path.relpath(src, page_dir).replace(os.sep, "/")
                cap = f"{s} {tag}" if old else s
                cells.append(f'<figure><a href="{full}"><img loading="lazy" src="{t}" alt="{html.escape(sid)} {cap}"></a>'
                             f"<figcaption>{cap}</figcaption></figure>")
        rows.append(f'<section><h3>{n}. {html.escape(shot)} <code>{html.escape(sid)}</code></h3>'
                    f'<div class="row">{"".join(cells)}</div></section>')

    title = f"Review shots: {a.after.name}" + (f" (before: {a.before.name})" if a.before else "")
    page.write_text(f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>{html.escape(title)}</title>
<style>
body{{margin:0;background:#16130f;color:#eee6d8;font:15px/1.5 system-ui,sans-serif}}
.wrap{{max-width:2000px;margin:0 auto;padding:16px}}
h1{{font-size:22px;margin:0 0 4px}} h2{{margin:28px 0 6px;border-bottom:1px solid #4a4032}}
h3{{font-size:15px;margin:14px 0 6px}} code{{color:#c9b48a}}
.row{{display:flex;gap:10px;flex-wrap:wrap}}
figure{{margin:0;flex:1 1 300px;max-width:640px}} img{{width:100%;display:block;border:1px solid #4a4032}}
figcaption{{font-size:13px;color:#b8ab95}} .none{{opacity:.5}}
p{{color:#b8ab95;margin:0 0 8px}}
</style></head><body><div class="wrap">
<h1>{html.escape(title)}</h1>
<p>{n} shots at {", ".join(sizes)}. Note each problem as an item in docs/review/fixlist.md with its id
(for example B3-HUD-2) and the shot name. Click a picture for full size.</p>
{"".join(rows)}
</div></body></html>
""", encoding="utf-8")
    print(f"{n} shots -> {page}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
