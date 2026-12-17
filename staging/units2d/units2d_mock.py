r"""Look check sheets for units2d_jobs.py: each look's cut-outs on the real field plate at game size,
next to two paintings already in the game, plus a big sheet of the full cut-outs.

  E:\AI\ComfyUI\.venv\Scripts\python.exe staging/units2d/units2d_mock.py [--seed 9300] [--pick id=seed,...]
Writes staging/units2d/sheets/look_field.jpg and look_full.jpg.
"""
from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = Path(r"E:\AI\out\princess\units2d")
SHEETS = ROOT / "staging" / "units2d" / "sheets"
FONT = ROOT / "art" / "fonts"
NAMES = {"A": "A  same as now", "B": "B  bold ink", "C": "C  gouache", "D": "D  oil painting",
         "E": "E  watercolor and ink", "F": "F  dark and gritty", "G": "G  medieval manuscript",
         "Z1": "Z1  graphic novel", "Z2": "Z2  stylized game", "Z3": "Z3  linocut print", "Z4": "Z4  old oil painting",
         "Z5": "Z5  paper puppet", "Z6": "Z6  storybook gouache"}
LOOKS = list(NAMES)
SET = ["gate_spearman", "battle_priest", "_enemy_raiders", "brannoc_the_ram"]
OLD = ["knight_commander", "royal_champion"]


def font(size: int) -> ImageFont.FreeTypeFont:
    for f in sorted(FONT.rglob("*.ttf")):
        if "Alegreya" in f.name and "Bold" in f.name:
            return ImageFont.truetype(str(f), size)
    return ImageFont.load_default()


def cut(p: Path) -> Image.Image:
    im = Image.open(p).convert("RGBA")
    bb = im.getbbox()
    return im.crop(bb) if bb else im


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--seed", type=int, default=9300)
    ap.add_argument("--pick", default="")
    ap.add_argument("--looks", default="")
    ap.add_argument("--tag", default="")
    o = ap.parse_args()
    looks = o.looks.split(",") if o.looks else LOOKS
    pick = dict(kv.split("=") for kv in o.pick.split(",") if kv)
    SHEETS.mkdir(parents=True, exist_ok=True)
    plate = Image.open(ROOT / "art" / "field" / "plate_clear.jpg").convert("RGBA").resize((1280, 800))
    f = font(30)
    rows = []
    for lk in looks:
        base = plate.crop((0, 230, 1280, 560)).copy()
        d = ImageDraw.Draw(base)
        units = [(cut(ROOT / "art" / "units2d" / f"{u}.png"), 130) for u in OLD]
        for u in SET:
            p = OUT / lk / f"{u}_{pick.get(u, o.seed)}_cutout.png"
            if p.exists():
                units.append((cut(p), 195 if u.startswith(("brannoc", "vex", "lord")) else 130))
        x = 90
        for im, h in units:
            w = int(im.width * h / im.height)
            sp = im.resize((w, h), Image.LANCZOS)
            sh = Image.new("RGBA", (w, 14), (0, 0, 0, 0))
            ImageDraw.Draw(sh).ellipse((0, 0, w, 14), fill=(0, 0, 0, 110))
            base.alpha_composite(sh, (x, 290 - 7))
            base.alpha_composite(sp, (x, 290 - h))
            x += max(w, 70) + 70
        d.rectangle((0, 0, 1280, 44), fill=(23, 20, 27, 230))
        d.text((14, 4), NAMES[lk] + "   (first 2 = in the game now)", font=f, fill=(239, 231, 212))
        rows.append(base)
    sheet = Image.new("RGB", (1280, sum(r.height for r in rows)))
    y = 0
    for r in rows:
        sheet.paste(r, (0, y))
        y += r.height
    sheet.save(SHEETS / f"look_field{o.tag}.jpg", quality=90)

    # full size cut-outs, one row per look
    th = 520
    rows = []
    for lk in looks:
        tiles = []
        for u in SET:
            p = OUT / lk / f"{u}_{pick.get(u, o.seed)}_cutout.png"
            if p.exists():
                im = cut(p)
                tiles.append(im.resize((int(im.width * th / im.height), th), Image.LANCZOS))
        w = sum(t.width + 20 for t in tiles) + 20
        row = Image.new("RGB", (max(w, 600), th + 70), (74, 79, 87))
        ImageDraw.Draw(row).text((14, 8), NAMES[lk], font=f, fill=(239, 231, 212))
        x = 20
        for t in tiles:
            row.paste(t, (x, 55), t)
            x += t.width + 20
        rows.append(row)
    W = max(r.width for r in rows)
    sheet = Image.new("RGB", (W, sum(r.height for r in rows)), (74, 79, 87))
    y = 0
    for r in rows:
        sheet.paste(r, (0, y))
        y += r.height
    sheet.save(SHEETS / f"look_full{o.tag}.jpg", quality=88)
    print("sheets in", SHEETS)


if __name__ == "__main__":
    main()
