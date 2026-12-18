r"""Score painted frames against their guide masks and pick the best seed per frame (the automatic pose check).

    python tools/units/check.py GUIDE_DIR PAINT_DIR [--min-iou 0.7]

For every painted cut-out <facing>_<pose>_<guide>_s<seed>.png it compares the painted figure (alpha) with the guide's
mask (same frame, scaled to the same size):
  shape  = overlap of the two outlines (intersection / union). Low = pose or size drifted.
  prop   = share of the guide's prop area (blue) that is still painted. Low = the book/weapon went missing.
  spill  = share of the painted figure outside the guide outline, grown by 3%. High = extra stuff was added.
score = shape + 0.5 * prop - spill. Writes PAINT_DIR/check.json (all scores + picks) and PAINT_DIR/check.jpg.
Frames whose best try still fails (shape < --min-iou or prop < 0.6) are listed for a person to look at.
Needs Pillow and numpy.
"""
import argparse
import json
import re
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

PAT = re.compile(r"^(?P<key>(front|back)_[a-z]+)_(?P<guide>[a-z0-9]+)_s(?P<seed>\d+)\.png$")


def load_mask(path: Path, size) -> tuple[np.ndarray, np.ndarray]:
    m = Image.open(path).convert("RGBA").resize(size, Image.NEAREST)
    a = np.asarray(m)
    fig = a[..., 3] > 128
    prop = fig & (a[..., 2] > 128) & (a[..., 0] < 100)
    return fig, prop


def score(paint: Path, mask: Path) -> dict:
    im = Image.open(paint).convert("RGBA")
    fig_p = np.asarray(im)[..., 3] > 128
    fig_g, prop_g = load_mask(mask, im.size)
    grown = np.asarray(Image.fromarray(fig_g.astype(np.uint8) * 255).filter(ImageFilter.MaxFilter(
        max(3, (int(im.width * 0.03) // 2) * 2 + 1)))) > 0
    inter, union = (fig_p & fig_g).sum(), (fig_p | fig_g).sum()
    shape = float(inter / union) if union else 0.0
    prop = float((fig_p & prop_g).sum() / prop_g.sum()) if prop_g.sum() else 1.0
    spill = float((fig_p & ~grown).sum() / max(1, fig_p.sum()))
    return {"shape": round(shape, 3), "prop": round(prop, 3), "spill": round(spill, 3),
            "score": round(shape + 0.5 * prop - spill, 3)}


def main() -> None:
    a = argparse.ArgumentParser()
    a.add_argument("guides")
    a.add_argument("paint")
    a.add_argument("--min-iou", type=float, default=0.7)
    o = a.parse_args()
    gd, pd = Path(o.guides), Path(o.paint)
    rows: dict[str, list] = {}
    for p in sorted(pd.glob("*.png")):
        m = PAT.match(p.name)
        if not m:
            continue
        s = score(p, gd / f"{m['key']}_mask.png")
        s.update(file=p.name, guide=m["guide"], seed=int(m["seed"]))
        rows.setdefault(m["key"], []).append(s)
    picks, review = {}, []
    for key, tries in rows.items():
        best = max(tries, key=lambda t: t["score"])
        picks[key] = best["file"]
        if best["shape"] < o.min_iou or best["prop"] < 0.6:
            review.append(key)
        for guide in sorted({t["guide"] for t in tries}):
            gb = max((t for t in tries if t["guide"] == guide), key=lambda t: t["score"])
            picks[f"{key}@{guide}"] = gb["file"]
    passed = [t for ts in rows.values() for t in ts if t["shape"] >= o.min_iou and t["prop"] >= 0.6]
    total = sum(len(t) for t in rows.values())
    out = {"min_iou": o.min_iou, "passed": len(passed), "total": total, "picks": picks, "review": review, "scores": rows}
    (pd / "check.json").write_text(json.dumps(out, indent=1))
    print(f"{len(passed)}/{total} tries pass; frames for a person to look at: {review or 'none'}")
    tags = sorted({t["guide"] for ts in rows.values() for t in ts})
    by_tag = {g: round(float(np.mean([t["shape"] for ts in rows.values() for t in ts if t["guide"] == g])), 3) for g in tags}
    out["mean_shape_by_method"] = by_tag
    (pd / "check.json").write_text(json.dumps(out, indent=1))
    print("mean shape by method:", by_tag)
    # contact sheet: one row per frame, guide mask first, then every try with its numbers
    keys = sorted(rows)
    n = max(len(rows[k]) for k in keys)
    W, H = 160, 200
    sheet = Image.new("RGB", (W * (n + 1), (H + 30) * len(keys)), (40, 36, 32))
    d = ImageDraw.Draw(sheet)
    for r, key in enumerate(keys):
        y = r * (H + 30)
        g = Image.open(gd / f"{key}_flat.png").convert("RGBA").resize((W, H))
        sheet.paste(g, (0, y + 30), g)
        d.text((4, y + 4), key, fill=(240, 230, 210))
        for c, t in enumerate(sorted(rows[key], key=lambda t: (t["guide"], t["seed"]))):
            im = Image.open(pd / t["file"]).convert("RGBA")
            im.thumbnail((W, H))
            sheet.paste(im, ((c + 1) * W, y + 30), im)
            ok = t["shape"] >= o.min_iou and t["prop"] >= 0.6
            col = (255, 230, 120) if t["file"] == picks[key] else (140, 220, 140) if ok else (230, 120, 110)
            d.text(((c + 1) * W + 4, y + 4), f"{t['guide']} s{t['seed']}", fill=col)
            d.text(((c + 1) * W + 4, y + 16), f"{t['shape']:.2f} {t['prop']:.2f} {t['spill']:.2f}", fill=col)
    sheet.save(pd / "check.jpg", quality=85)


if __name__ == "__main__":
    main()
