r"""Turn a unit's picked painted frames into a game-ready frame set: cut-out + matching normal map + frames.json.

    python tools/units/prep.py GUIDE_DIR PAINT_DIR OUT_DIR [--guide flat|clay]

Uses PAINT_DIR/check.json (from check.py) to pick the best try per frame (or the best of one guide kind).
Every frame keeps the guide's canvas (same size, feet on the same pixel), so poses swap in place and the
hand spot from anchors.json is exact. The normal map comes from the guide render; where the painting sticks out
past the guide, the normal faces the camera. Needs Pillow and numpy.
"""
import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image


def main() -> None:
    a = argparse.ArgumentParser()
    a.add_argument("guides")
    a.add_argument("paint")
    a.add_argument("out")
    a.add_argument("--guide", default="")
    a.add_argument("--force", default="", help="frame=seed[@method] list that overrides the pick, e.g. front_release=2,back_strike=2@flati2i65")
    a.add_argument("--trim", type=int, default=0,
                   help="cut the painting back to the guide outline grown by this many pixels, so a frame the painter "
                        "made bigger (a flared skirt, a fatter body) keeps the model's size; 0 = off")
    a.add_argument("--prop-fill", action="store_true",
                   help="where the cut-out lost the weapon (a white blade on a white backdrop), paste the guide's flat prop")
    a.add_argument("--unit", default="", help="tools/units/units/<id>.json: copies its anim map (always pass it)")
    a.add_argument("--prefer-seed", type=int, default=0,
                   help="use this seed wherever it passes the check (pick by eye), else the best score")
    o = a.parse_args()
    gd, pd, od = Path(o.guides), Path(o.paint), Path(o.out)
    od.mkdir(parents=True, exist_ok=True)
    anchors = json.loads((gd / "anchors.json").read_text())
    check = json.loads((pd / "check.json").read_text())
    picks = check["picks"]
    if o.guide:   # best try of that guide/method kind
        picks = {k: picks[f"{k}@{o.guide}"] for k in check["scores"] if f"{k}@{o.guide}" in picks}
    if o.prefer_seed:
        for key, tries in check["scores"].items():
            ok = [t for t in tries if t["seed"] == o.prefer_seed and (not o.guide or t["guide"] == o.guide) and t["shape"] >= check["min_iou"] and t["prop"] >= 0.6]
            if ok:
                picks[key] = ok[0]["file"]
    for item in filter(None, o.force.split(",")):
        key, seed = item.split("=")              # seed, or seed@method to take this frame from another method
        seed, _, kind = seed.partition("@")
        kind = kind or o.guide
        picks[key] = next(t["file"] for t in check["scores"][key] if t["seed"] == int(seed) and (not kind or t["guide"] == kind))
    res = tuple(anchors["camera"]["res"])
    hand_key = anchors.get("spell_hand", "hand_r")
    foot = anchors["camera"]["foot_px"]
    facings: dict = {}
    fig_h = 0
    for key, fr in anchors["frames"].items():
        facing, pose = key.split("_", 1)
        pick = picks.get(key)
        if not pick:
            continue
        im = Image.open(pd / pick).convert("RGBA").resize(res, Image.LANCZOS)
        if o.trim:
            from PIL import ImageFilter
            keep = Image.open(gd / f"{key}_mask.png").getchannel("A").point(lambda v: 255 if v > 128 else 0)
            keep = keep.filter(ImageFilter.MaxFilter(2 * o.trim + 1)).filter(ImageFilter.GaussianBlur(1))
            im.putalpha(Image.fromarray(np.minimum(np.asarray(im.getchannel("A")), np.asarray(keep))))
        if o.prop_fill:
            m = np.asarray(Image.open(gd / f"{key}_mask.png").convert("RGBA"))
            prop = (m[..., 2] > 128) & (m[..., 0] < 100) & (m[..., 3] > 128)
            arr = np.asarray(im).copy()
            hole = prop & (arr[..., 3] < 128)
            flat = np.asarray(Image.open(gd / f"{key}_flat.png").convert("RGBA"))
            arr[hole] = flat[hole]
            im = Image.fromarray(arr)
        im.save(od / f"{key}.png")
        nrm = np.asarray(Image.open(gd / f"{key}_normal.png").convert("RGBA")).copy()
        flat = nrm[..., 3] < 128
        nrm[flat] = (128, 128, 255, 255)
        nrm[..., 3] = 255
        Image.fromarray(nrm[..., :3]).save(od / f"{key}_n.png")
        if key == "front_idle":
            bb = im.getchannel("A").point(lambda v: 255 if v > 128 else 0).getbbox()
            fig_h = foot[1] - bb[1]   # head to feet (a sword below the feet doesn't count)
        facings.setdefault(facing, {})[pose] = {"img": f"{key}.png", "normal": f"{key}_n.png", "hand": fr[hand_key],
                                                "foot": foot, "flip": False, "from": pick}
    out = {"about": "3D-guided klein poses (tools/units), facing screen right", "fig_h": fig_h, "facings": facings}
    if o.unit:
        # the game reads which poses make the attack from "anim" (without it every unit plays one generic pose)
        u = json.loads(Path(o.unit).read_text())
        out["unit"] = od.name
        out["anim"] = u["anim"]
    (od / "frames.json").write_text(json.dumps(out, indent=1))
    print("frames:", sum(len(v) for v in facings.values()), "->", od)


if __name__ == "__main__":
    main()
