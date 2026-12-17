r"""Look round 2: unit sprites (cut-outs) and mock screens at the real 1280x800 size.

  E:\AI\ComfyUI\.venv\Scripts\python.exe staging/look/look_mock.py sprites   # needs ComfyUI
  E:\AI\ComfyUI\.venv\Scripts\python.exe staging/look/look_mock.py mock      # needs r2_plate + sprites

The mock is a readability test, not a UI design: a plain HUD in the current layout over a painted plate,
units as 2D sprites at true board size.
"""
from __future__ import annotations

import sys
from pathlib import Path

import look_jobs as L

C = L.C
SPR = L.OUT / "r2_sprites"
MOCK = L.OUT / "r2_mock"
FONTS = L.ROOT / "art" / "fonts"

SPRITES = {
    "isolde": (L.ROMANCE["isolde"], True),
    "maren": (L.ROMANCE["maren"], False),
    "sera": (L.ROMANCE["sera"], False),
    "elodie": (L.ROMANCE["elodie"], False),
    "greta": (L.ROMANCE["greta"], False),
    "kes": (L.ROMANCE["kes"], False),
    "wren": (L.ROMANCE["wren"], False),
    "astrid": (L.ROMANCE["astrid"], False),
}
RAIDER = "1boy, solo, mature male, adult, raider, red leather and iron armor, horned helmet, axe, round shield, angry"


def sprites() -> None:
    jobs = [(k, L.IL_W + t, lora) for k, (t, lora) in SPRITES.items()]
    jobs.append(("raider", RAIDER, False))
    for k, tags, lora in jobs:
        dst = SPR / f"{k}.png"
        if dst.exists():
            continue
        g = C.load_workflow("illustrious_txt2img")
        C.remove(g, "@save_final")
        if lora:
            C.set_input(g, "@lora", "lora_name", L.LORA)
        else:
            C.rewire(g, [C.node_id(g, "@lora"), 0], [C.node_id(g, "@checkpoint"), 0])
            C.rewire(g, [C.node_id(g, "@lora"), 1], [C.node_id(g, "@checkpoint"), 1])
            C.remove(g, "@lora")
        C.prune(g)
        C.set_input(g, "@positive", "text", L.IL_POS + tags + ", full body, standing, three-quarter view, simple background, white background")
        C.set_input(g, "@negative", "text", L.IL_NEG)
        C.set_input(g, "@size", "width", 832); C.set_input(g, "@size", "height", 1216)
        C.set_input(g, "@base", "seed", 9100); C.set_input(g, "@hires", "seed", 9100)
        C.set_input(g, "@hires_scale", "scale_by", 1.25)
        out = C.run(g, SPR / "_tmp")
        SPR.mkdir(parents=True, exist_ok=True)
        out["@save_cutout"][0].replace(dst)
        out["@save"][0].replace(SPR / f"{k}_full.png")
        print("sprite", dst.name, flush=True)


# ---------------------------------------------------------------- mock

def font(name: str, size: int):
    from PIL import ImageFont
    return ImageFont.truetype(str(FONTS / name), size)


def panel(d, box, r=10):
    d.rounded_rectangle(box, r, fill=(24, 20, 16, 215), outline=(201, 160, 72, 255), width=2)


def cropped(im):
    bb = im.getbbox()
    return im.crop(bb) if bb else im


BOARD = {"near_y": 610, "far_y": 330, "shrink": 0.38, "width": 760}


def board_point(col: float, row: float) -> tuple[float, float, float]:
    """Hex centre on screen for col 0-6, row 0 (near, your back row) to 7 (far). Returns x, y, scale."""
    near_y, far_y = BOARD["near_y"], BOARD["far_y"]
    t = row / 7
    y = near_y + (far_y - near_y) * (t ** 0.92)
    s = 1.0 - BOARD["shrink"] * t
    width = BOARD["width"] * s
    x = 640 - width / 2 + (col + (0.5 if row % 2 else 0)) * width / 6.5
    return x, y, s


def draw_grid(ov, d):
    import math
    for row in range(8):
        for col in range(7):
            x, y, s = board_point(col, row)
            rx, ry = 52 * s * BOARD["width"] / 760, BOARD.get("ry", 26) * s
            pts = [(x + rx * math.cos(math.radians(a)), y + ry * math.sin(math.radians(a))) for a in range(30, 390, 60)]
            mine = row < 4
            d.polygon(pts, outline=(150, 210, 255, 150) if mine else (255, 140, 120, 110), width=2)


def put_sprite(base, im, col, row, h_px):
    x, y, s = board_point(col, row)
    h = int(h_px * s)
    sp = cropped(im)
    w = int(sp.width * h / sp.height)
    sp = sp.resize((w, h))
    from PIL import Image, ImageDraw
    sh = Image.new("RGBA", (w, max(8, h // 8)), (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse((0, 0, w, sh.height), fill=(0, 0, 0, 110))
    base.alpha_composite(sh, (int(x - w / 2), int(y - sh.height / 2)))
    base.alpha_composite(sp, (int(x - w / 2), int(y - h)))
    return x, y - h


def mock_fight(plate: Path, out: Path, unit_h: int, bench: bool = False) -> None:
    from PIL import Image, ImageDraw
    base = Image.open(plate).convert("RGBA").resize((1280, 800))
    ov = Image.new("RGBA", base.size, (0, 0, 0, 0))
    draw_grid(ov, ImageDraw.Draw(ov))
    base.alpha_composite(ov)
    S = {k: Image.open(SPR / f"{k}.png").convert("RGBA") for k in list(SPRITES) + ["raider"] if (SPR / f"{k}.png").exists()}
    d = ImageDraw.Draw(base)
    # enemies far side, yours near side (draw far rows first)
    raider_spots = [(1, 6), (3, 6), (5, 6), (2, 5), (4, 5), (0, 7), (6, 7)]
    mine = [("isolde", 2, 3), ("sera", 4, 3), ("greta", 3, 2), ("maren", 1, 1), ("elodie", 5, 1), ("kes", 3, 0), ("wren", 6, 0)]
    for col, row in sorted(raider_spots, key=lambda p: -p[1]):
        if "raider" in S:
            x, top = put_sprite(base, S["raider"], col, row, unit_h)
            bar(d, x, top, 0.8, (200, 60, 60))
    for k, col, row in sorted(mine, key=lambda p: -p[2]):
        if k in S:
            x, top = put_sprite(base, S[k], col, row, unit_h)
            bar(d, x, top, 1.0, (90, 200, 90))
    if bench:
        for i, k in enumerate(["astrid", "isolde", None, None, None, None, None, None, None]):
            x = 250 + i * 88
            d.ellipse((x - 34, BOARD["bench_y"] - 9, x + 34, BOARD["bench_y"] + 9), outline=(201, 160, 72), width=2)
            if k and k in S:
                sp = cropped(S[k]); h = int(unit_h * 0.8); w = int(sp.width * h / sp.height)
                base.alpha_composite(sp.resize((w, h)), (int(x - w / 2), BOARD["bench_y"] - h + 4))
    hud(base, "Night 2", fight=True)
    base.convert("RGB").save(out, quality=92)


def bar(d, x, top, frac, col):
    w = 40
    d.rectangle((x - w / 2, top - 10, x + w / 2, top - 5), fill=(20, 20, 20))
    d.rectangle((x - w / 2, top - 10, x - w / 2 + w * frac, top - 5), fill=col)
    d.rectangle((x - w / 2, top - 4, x + w / 2, top - 2), fill=(60, 120, 220))


def hud(base, title, fight: bool) -> None:
    from PIL import Image, ImageDraw
    ov = Image.new("RGBA", base.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    f, fb, fh = font("AlegreyaSans-Regular.ttf", 17), font("AlegreyaSans-Bold.ttf", 18), font("Cinzel.ttf", 22)
    panel(d, (14, 12, 264, 62))
    d.rounded_rectangle((60, 26, 250, 48), 4, fill=(60, 20, 20)); d.rounded_rectangle((60, 26, 220, 48), 4, fill=(190, 50, 50))
    d.text((128, 27), "34 / 40", font=fb, fill="white")
    panel(d, (440, 12, 840, 58))
    d.text((458, 20), title, font=fh, fill=(230, 196, 110))
    for i in range(7):
        c = (110, 200, 110) if i < 3 else (70, 70, 70)
        d.ellipse((610 + i * 26, 28, 626 + i * 26, 44), fill=c)
    if fight:
        panel(d, (14, 76, 214, 250))
        for i, (t, n) in enumerate([("Knight", "3 / 4"), ("Mage", "2 / 2"), ("Archer", "2 / 4"), ("Cleric", "1 / 2")]):
            d.text((30, 88 + i * 38), t, font=fb, fill="white"); d.text((150, 88 + i * 38), n, font=f, fill=(230, 196, 110))
        panel(d, (8, 678, 1272, 794))
        names = ["maren", "astrid", "greta", "elodie", "sera"]
        for i, k in enumerate(names):
            x0 = 220 + i * 176
            d.rounded_rectangle((x0, 686, x0 + 168, 786), 6, fill=(40, 34, 28), outline=(120, 170, 220), width=2)
            p = SPR / f"{k}_full.png"
            if p.exists():
                im = Image.open(p).convert("RGBA")
                im = im.crop((int(im.width * .2), int(im.height * .05), int(im.width * .8), int(im.height * .05) + int(im.width * .6 * 96 / 164)))
                ov.alpha_composite(im.resize((164, 96)), (x0 + 2, 688))
            d.rectangle((x0 + 2, 760, x0 + 166, 784), fill=(20, 16, 12, 220))
            d.text((x0 + 8, 761), k.capitalize(), font=fb, fill="white"); d.text((x0 + 140, 761), f"{(i % 4) + 1}", font=fb, fill=(230, 196, 110))
        d.text((40, 700), "Level 5", font=fh, fill=(230, 196, 110)); d.text((40, 740), "Reroll 2", font=fb, fill="white")
        d.text((1124, 704), "12 gold", font=fh, fill=(230, 196, 110))
    else:
        panel(d, (980, 76, 1266, 230))
        d.text((996, 86), "Tonight", font=fh, fill=(230, 196, 110))
        d.text((996, 120), "Storm\n+ Mage   - Archer\nEnemies: Raiders", font=f, fill="white", spacing=6)
        panel(d, (1050, 720, 1266, 786)); d.text((1088, 740), "Start Night", font=fh, fill=(230, 196, 110))
        panel(d, (300, 720, 1000, 786))
        for i, k in enumerate(["isolde", "maren", "greta", "elodie", "sera", "kes", "wren", "astrid"]):
            p = SPR / f"{k}_full.png"
            if p.exists():
                im = Image.open(p).convert("RGBA")
                im = im.crop((int(im.width * .3), int(im.height * .06), int(im.width * .7), int(im.height * .06) + int(im.width * .4)))
                ov.alpha_composite(im.resize((56, 56)), (320 + i * 84, 725))
    base.alpha_composite(ov)


def mock_day(plate: Path, out: Path) -> None:
    from PIL import Image
    base = Image.open(plate).convert("RGBA").resize((1280, 800))
    hud(base, "Day 2", fight=False)
    base.convert("RGB").save(out, quality=92)


def mock3() -> None:
    MOCK.mkdir(parents=True, exist_ok=True)
    BOARD.update(near_y=560, far_y=250, shrink=0.22, width=820, ry=30, bench_y=652)
    items = []
    for p in sorted((L.OUT / "r3_plate").glob("flip_*.png")):
        out = MOCK / f"r3_{p.stem}.jpg"
        mock_fight(p, out, 120, bench=True)
        items.append((out, p.stem))
    print("sheet", L.sheet("r3_mock", items))


def mock() -> None:
    MOCK.mkdir(parents=True, exist_ok=True)
    plates = sorted((L.OUT / "r2_plate2").glob("field_plate_*.png")) or sorted((L.OUT / "r2_plate").glob("field_plate_*.png"))
    items = []
    for i, p in enumerate(plates):
        for h in (95, 130):
            out = MOCK / f"fight_{i}_unit{h}.jpg"
            mock_fight(p, out, h)
            items.append((out, f"fight plate {i + 1}, units {h}px"))
    for i, p in enumerate(sorted((L.OUT / "r2_plate").glob("hub_plate_*.png"))):
        out = MOCK / f"day_{i}.jpg"
        mock_day(p, out)
        items.append((out, f"day plate {i + 1}"))
    print("sheet", L.sheet("r2_mock", items))


if __name__ == "__main__":
    {"sprites": sprites, "mock": mock, "mock3": mock3}[sys.argv[1]]()
