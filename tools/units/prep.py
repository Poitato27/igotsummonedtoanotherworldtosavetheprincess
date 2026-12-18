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
    o = a.parse_args()
    gd, pd, od = Path(o.guides), Path(o.paint), Path(o.out)
    od.mkdir(parents=True, exist_ok=True)
    anchors = json.loads((gd / "anchors.json").read_text())
    picks = json.loads((pd / "check.json").read_text())["picks"]
    res = tuple(anchors["camera"]["res"])
    hand_key = anchors.get("spell_hand", "hand_r")
    foot = anchors["camera"]["foot_px"]
    facings: dict = {}
    fig_h = 0
    for key, fr in anchors["frames"].items():
        facing, pose = key.split("_", 1)
        pick = picks.get(f"{key}@{o.guide}" if o.guide else key)
        if not pick:
            continue
        im = Image.open(pd / pick).convert("RGBA").resize(res, Image.LANCZOS)
        im.save(od / f"{key}.png")
        nrm = np.asarray(Image.open(gd / f"{key}_normal.png").convert("RGBA")).copy()
        flat = nrm[..., 3] < 128
        nrm[flat] = (128, 128, 255, 255)
        nrm[..., 3] = 255
        Image.fromarray(nrm[..., :3]).save(od / f"{key}_n.png")
        if key == "front_idle":
            bb = im.getchannel("A").point(lambda v: 255 if v > 128 else 0).getbbox()
            fig_h = bb[3] - bb[1]
        facings.setdefault(facing, {})[pose] = {"img": f"{key}.png", "normal": f"{key}_n.png", "hand": fr[hand_key],
                                                "foot": foot, "flip": False, "from": pick}
    out = {"about": "3D-guided klein poses (tools/units), facing screen right", "fig_h": fig_h, "facings": facings}
    (od / "frames.json").write_text(json.dumps(out, indent=1))
    print("frames:", sum(len(v) for v in facings.values()), "->", od)


if __name__ == "__main__":
    main()
