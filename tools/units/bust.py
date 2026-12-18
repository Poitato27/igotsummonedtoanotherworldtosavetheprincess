"""Shop-card busts: game/art/units/<id>/bust.png, head and shoulders cut from the front idle frame.

    python tools/units/bust.py            # every unit with a frames.json
    python tools/units/bust.py sera kes   # only these

Same spot as the Portrait face crop (foot point and fig_h from frames.json), a bit wider so the shoulders show.
Run it again after a unit gets new frames.
"""
import json
import sys
from pathlib import Path

from PIL import Image

UNITS = Path(__file__).resolve().parents[2] / "game" / "art" / "units"
SIZE = 256


def bust(d: Path) -> bool:
    f = json.loads((d / "frames.json").read_text())
    if "facings" not in f or f.get("unit") is None and "front" not in f["facings"]:
        return False
    idle = f["facings"]["front"].get("idle")
    if not idle:
        return False
    im = Image.open(d / idle["img"]).convert("RGBA")
    if "fig_h_measured" in f:
        # animals stand sideways and their fig_h is scaled for the board: show the whole beast instead
        box = im.getbbox()
        w, h = box[2] - box[0], box[3] - box[1]
        side = max(w, h) * 1.06
        sq = Image.new("RGBA", (round(side), round(side)), (0, 0, 0, 0))
        sq.alpha_composite(im.crop(box), (round((side - w) / 2), round(side - h - side * 0.03)))
        sq.resize((SIZE, SIZE), Image.LANCZOS).save(d / "bust.png")
        return True
    fig = float(f.get("fig_h", 260))
    side = fig * 0.5
    top = float(idle["foot"][1]) - fig - fig * 0.04
    left = float(idle["foot"][0]) - side * 0.5
    out = Image.new("RGBA", (round(side), round(side)), (0, 0, 0, 0))
    out.alpha_composite(im, (-round(left), -round(top)))   # parts outside the frame stay clear
    out.resize((SIZE, SIZE), Image.LANCZOS).save(d / "bust.png")
    return True


def main() -> None:
    names = sys.argv[1:] or sorted(p.name for p in UNITS.iterdir() if (p / "frames.json").exists())
    for n in names:
        print(n, "ok" if bust(UNITS / n) else "skipped (no front idle)")


if __name__ == "__main__":
    main()
