r"""Ship the picked look-C paintings: board cut-out (art/units2d/<id>.png, 300 px tall like the others) and, for
player units, shop card art (art/cards/<id>.jpg, 264x222 upper-body crop on a dusk backdrop). Both go through
tools/art/promote.py so they get a provenance entry.

  E:\AI\ComfyUI\.venv\Scripts\python.exe staging/units2d/units2d_place.py
"""
from __future__ import annotations

import subprocess
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = Path(r"E:\AI\out\princess\units2d\C")
TMP = Path(r"E:\AI\out\princess\units2d\ship")
PICKS = {
    "gate_spearman": 9401, "flame_squire": 9401, "castle_archer": 9402, "flame_acolyte": 9402,
    "shieldbearer": 9402, "ember_archer": 9502, "battle_priest": 9400, "flame_high_priestess": 9400,
    "elven_druid": 9401, "_enemy_shieldwall": 9402, "_enemy_raiders": 9401, "_enemy_engineers": 9400,
    "_enemy_ambushers": 9501, "brannoc_the_ram": 9401, "vex_the_night_hunter": 9401, "lord_malgrave": 9401,
}
PLAYER = {"gate_spearman", "flame_squire", "castle_archer", "flame_acolyte", "shieldbearer", "ember_archer",
          "battle_priest", "flame_high_priestess", "elven_druid"}
BY = "Claude (look C picked by Jorn in the project thread, 17 Dec 2026; each image checked by hand)"


def card(cut: Image.Image) -> Image.Image:
    """Upper body: top 45% of the figure, 264:222, centred on the figure's mass in that band."""
    bb = cut.getbbox()
    fig_h = bb[3] - bb[1]
    h = int(fig_h * 0.45)
    w = int(h * 264 / 222)
    band = cut.crop((0, bb[1], cut.width, bb[1] + h)).getchannel("A")
    cols = [sum(band.crop((x, 0, x + 1, h)).getdata()) for x in range(0, cut.width, 4)]
    tot = sum(cols) or 1
    cx = int(sum(i * 4 * c for i, c in enumerate(cols)) / tot)
    top = max(0, bb[1] - int(fig_h * 0.03))
    left = min(max(0, cx - w // 2), cut.width - w)
    fig = cut.crop((left, top, left + w, top + h))
    bg = Image.new("RGBA", fig.size)
    for y in range(fig.height):  # dusk: navy top to slate bottom
        t = y / fig.height
        c = tuple(int(a + (b - a) * t) for a, b in zip((31, 46, 90), (74, 79, 87))) + (255,)
        bg.paste(c, (0, y, fig.width, y + 1))
    bg.alpha_composite(fig)
    return bg.convert("RGB").resize((264, 222), Image.LANCZOS)


def promote(src: Path, target: str, how: str) -> None:
    subprocess.run([sys.executable, str(ROOT / "tools/art/promote.py"), str(src), target, "--yes", "--force",
                    "--by", BY, "--source", how], check=True)


def main() -> None:
    TMP.mkdir(parents=True, exist_ok=True)
    for uid, seed in PICKS.items():
        cut = Image.open(SRC / f"{uid}_{seed}_cutout.png").convert("RGBA")
        how = (f"staging/units2d/units2d_jobs.py look C, {uid} seed {seed} (WAI-Illustrious-17 txt2img + BiRefNet cut-out); "
               f"units2d_place.py crop")
        fig = cut.crop(cut.getbbox())
        fig = fig.resize((round(fig.width * 300 / fig.height), 300), Image.LANCZOS)
        p = TMP / f"{uid}.png"
        fig.save(p)
        promote(p, f"art/units2d/{uid}.png", how + " to 300 px tall")
        if uid in PLAYER:
            c = TMP / f"{uid}.jpg"
            card(cut).save(c, quality=90)
            promote(c, f"art/cards/{uid}.jpg", how + " to a 264x222 upper-body card on a dusk gradient")
        print("shipped", uid, flush=True)


if __name__ == "__main__":
    main()
