r"""Unit look round 3 (17 Dec 2026): Jorn finds the Illustrious looks too "default AI". Same 4 test units in
Z-Image Turbo (Apache 2.0, already on the PC) with plain-English art directions that are not anime.

  E:\AI\ComfyUI\.venv\Scripts\python.exe staging/units2d/units2d_zimage.py [--only Z1,Z2] [--seeds 9300,9301]
Images: E:\AI\out\princess\units2d\<look>\<id>_<seed>.png (+ _cutout.png).
"""
from __future__ import annotations

import argparse
import time

import units2d_jobs as J

C = J.C

STYLES = {
    "Z1": "Painted like a European graphic novel: confident thick brush strokes, flat shapes, a few bold shadows, muted earth colors with strong heraldic blue and red accents, visible paper texture.",
    "Z2": "Stylized hand-painted game character concept art: chunky exaggerated proportions, big hands and boots, strong readable silhouette, textured brushwork, warm rim light, like a high-budget stylized strategy game.",
    "Z3": "A two-color linocut print look: bold carved black lines, flat fills in only a few colors, rough ink edges, hand-printed texture, medieval woodcut feel.",
    "Z4": "A classical oil painting: loose visible brushwork, dramatic chiaroscuro light from the upper left, deep rich colors, like an old master portrait study.",
    "Z5": "A flat paper cut-out puppet made of layered painted card: visible cut paper edges, simple painted details, slight drop shadows between layers, like a puppet theatre figure.",
    "Z6": "Painted in gouache like a classic fantasy storybook: soft matte colors, delicate ink outlines, gentle washes, warm cozy palette, hand-made feel.",
}
SUBJ = {
    "gate_spearman": "a cheerful 26-year-old woman guard with two thick brown braids and rosy cheeks, big grin, blue tabard over chain mail, round wooden shield and a long spear",
    "battle_priest": "a tough 44-year-old woman battle priest, grey-streaked dark hair in a bun, strong arms, laughing, white and blue priest robes over chain mail, a big war hammer, holy symbol on a chain",
    "_enemy_raiders": "an adult male raider in red leather and iron armor, horned helmet, fur cloak, hand axe and round shield, snarling, mid stride",
    "brannoc_the_ram": "a giant adult male siege knight in black and red plate armor, a helmet with curled ram horns, fur mantle, an enormous war hammer shaped like a ram's head, scarred and menacing",
}
FRAME = (" Full body, standing, three-quarter view facing right, whole figure visible from head to feet, "
         "plain white background, no ground, no text, no lettering. Adult proportions.")


def run_one(look: str, uid: str, seed: int) -> None:
    dst = J.OUT / look / f"{uid}_{seed}.png"
    if dst.exists():
        return
    g = C.load_workflow("zimage_turbo")
    C.set_input(g, "@positive", "text", f"Fantasy game unit art of {SUBJ[uid]}. {STYLES[look]}{FRAME}")
    C.set_input(g, "@size", "width", 832)
    C.set_input(g, "@size", "height", 1216)
    C.set_input(g, "@base", "seed", seed)
    t = C.load_workflow("illustrious_txt2img")
    for title in ("@bg_model", "@cutout", "@invert", "@join_alpha", "@save_cutout"):
        nid = C.node_id(t, title)
        g["c" + nid] = t[nid]
    for nid in [k for k in g if k.startswith("c")]:
        for k, v in g[nid]["inputs"].items():
            if isinstance(v, list):
                v[0] = "c" + v[0] if v[0] in ("13", "14", "15", "16") else v[0]
    dec = [C.node_id(g, "@decode"), 0]
    g[C.node_id(g, "@cutout")]["inputs"]["image"] = dec
    g[C.node_id(g, "@join_alpha")]["inputs"]["image"] = dec
    out = C.run(g, J.OUT / "_tmp")
    dst.parent.mkdir(parents=True, exist_ok=True)
    out["@save_cutout"][0].replace(dst.with_name(dst.stem + "_cutout.png"))
    out["@save"][0].replace(dst)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    ap.add_argument("--seeds", default="9300,9301")
    o = ap.parse_args()
    looks = o.only.split(",") if o.only else list(STYLES)
    t0 = time.time()
    for lk in looks:
        for uid in SUBJ:
            for s in (int(x) for x in o.seeds.split(",")):
                run_one(lk, uid, s)
                print(lk, uid, s, f"{time.time() - t0:.0f}s", flush=True)


if __name__ == "__main__":
    main()
