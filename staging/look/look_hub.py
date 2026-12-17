r"""Look round 4: the day hub as layers (empty yard + one cut-out per building and level).

  E:\AI\ComfyUI\.venv\Scripts\python.exe staging/look/look_hub.py gen     # base plates + building cut-outs
  E:\AI\ComfyUI\.venv\Scripts\python.exe staging/look/look_hub.py mock    # place buildings on a base

Test only: the game would paint buildings from a fixed camera (see docs/look/directions.md).
"""
from __future__ import annotations

import sys

import look_jobs as L

C = L.C
OUT = L.OUT / "r4_hub"
PAINT = L.Z_STYLE["paint"]
ISO = ("Isometric view from the same high angle as a city builder game, 35 degrees from above. "
       "A single small medieval building standing alone on a plain pure white background, nothing else in the picture, "
       "no ground, no grass, no people. ")
BUILD = {
    "treasury": {
        0: "An empty building plot: a square of packed dirt with a few wooden stakes, a rope and two small crates.",
        1: "A small stone treasury house with a heavy iron-bound door, a wooden roof and a small chest of gold coins by the door.",
        2: "A grand stone treasury with a shining gold dome roof, gold trim, blue banners and piles of gold coins by the door.",
    },
    "barracks": {
        0: "An empty building plot: a square of packed dirt with a few wooden stakes and a broken weapon rack.",
        1: "A long wooden barracks hall with a dark slate roof and a weapon rack with spears beside it.",
        2: "A big stone barracks with a dark slate roof, blue banners, a training yard with straw dummies and weapon racks.",
    },
    "chapel": {
        0: "An empty building plot: a square of packed dirt with a few wooden stakes and a small wooden cross.",
        1: "A small stone chapel with a dark blue slate roof, a bell tower and a colorful stained glass window.",
    },
    "market": {
        0: "An empty building plot: a square of packed dirt with a few wooden stakes and an empty cart.",
        1: "A small market square: three wooden stalls with striped cloth awnings, baskets of bread and fruit, colorful bunting.",
    },
}
BASE = ("An isometric view of the inside of a medieval castle on a bright morning, like a city builder game. Stone walls with "
        "round towers form a square around a big open yard of packed dirt and grass paths. The yard is completely empty: "
        "no buildings inside the walls, no people, only a few flowers, a well and a cobbled path from the gate. ")


def z_graph(prompt: str, seed: int, w: int, h: int, cutout: bool):
    g = C.load_workflow("zimage_turbo")
    C.set_input(g, "@positive", "text", prompt)
    C.set_input(g, "@size", "width", w); C.set_input(g, "@size", "height", h)
    C.set_input(g, "@base", "seed", seed)
    C.set_input(g, "@save", "filename_prefix", "look/hub")
    if cutout:
        il = C.load_workflow("illustrious_txt2img")
        dec = C.node_id(g, "@decode")
        for nid, title in (("13", "@bg_model"), ("14", "@cutout"), ("15", "@invert"), ("16", "@join_alpha"), ("17", "@save_cutout")):
            g["c" + nid] = il[C.node_id(il, title)]
        g["c14"]["inputs"].update(bg_removal_model=["c13", 0], image=[dec, 0])
        g["c15"]["inputs"].update(mask=["c14", 0])
        g["c16"]["inputs"].update(image=[dec, 0], alpha=["c15", 0])
        g["c17"]["inputs"].update(images=["c16", 0], filename_prefix="look/hub_cut")
    return g


def gen() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    jobs = [(f"base_{s}", BASE + PAINT, s, 1280, 800, False) for s in range(8000, 8004)]
    for b, levels in BUILD.items():
        for lv, txt in levels.items():
            for s in range(3):
                jobs.append((f"{b}_{lv}_{s}", ISO + txt + " " + PAINT + " No text.", 8100 + s, 1024, 1024, True))
    for name, prompt, seed, w, h, cut in jobs:
        dst = OUT / f"{name}.png"
        if dst.exists():
            continue
        out = C.run(z_graph(prompt, seed, w, h, cut), OUT / "_tmp")
        (out["@save_cutout"][0] if cut else out["@save"][0]).replace(dst)
        print(name, flush=True)
    items = [(OUT / f"{n}.png", n) for n, *_ in jobs]
    print("sheet", L.sheet("r4_hub_parts", items))


def mock() -> None:
    from PIL import Image
    import look_mock as M
    spots = {"treasury": (330, 330), "barracks": (640, 250), "chapel": (930, 340), "market": (640, 520)}
    sizes = {"treasury": 300, "barracks": 360, "chapel": 300, "market": 320}
    states = {"start": {"treasury": 0, "barracks": 0, "chapel": 0, "market": 0},
              "mid": {"treasury": 1, "barracks": 1, "chapel": 0, "market": 0},
              "late": {"treasury": 2, "barracks": 2, "chapel": 1, "market": 1}}
    items = []
    for base in sorted(OUT.glob("base_*.png")):
        for st, lv in states.items():
            im = Image.open(base).convert("RGBA").resize((1280, 800))
            for b, (x, y) in sorted(spots.items(), key=lambda kv: kv[1][1]):
                p = OUT / f"{b}_{lv[b]}_0.png"
                if not p.exists():
                    continue
                sp = M.cropped(Image.open(p).convert("RGBA"))
                w = sizes[b]; h = int(sp.height * w / sp.width)
                im.alpha_composite(sp.resize((w, h)), (x - w // 2, y - h // 2))
            M.hud(im, "Day 2", fight=False)
            out = OUT / f"mock_{base.stem}_{st}.jpg"
            im.convert("RGB").save(out, quality=92)
            items.append((out, f"{base.stem} {st}"))
    print("sheet", L.sheet("r4_hub_mock", items))


if __name__ == "__main__":
    {"gen": gen, "mock": mock}[sys.argv[1]]()
