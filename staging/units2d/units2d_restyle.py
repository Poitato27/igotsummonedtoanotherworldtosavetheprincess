r"""Restyle a painting that is already in the game into another look (img2img, keeps the design).

  E:\AI\ComfyUI\.venv\Scripts\python.exe staging/units2d/units2d_restyle.py B SRC.png NAME "tags" [--denoise 0.55]
Writes E:\AI\out\princess\units2d\<look>\<NAME>_restyle.png (+ _cutout.png).
"""
from __future__ import annotations

import argparse
from pathlib import Path

import units2d_jobs as J

C = J.C


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("look")
    ap.add_argument("src")
    ap.add_argument("name")
    ap.add_argument("tags")
    ap.add_argument("--denoise", type=float, default=0.55)
    ap.add_argument("--seed", type=int, default=9500)
    o = ap.parse_args()
    style, extra_neg = J.LOOKS[o.look]
    dst = J.OUT / o.look / f"{o.name}_restyle.png"
    g = C.load_workflow("illustrious_img2img")
    C.rewire(g, [C.node_id(g, "@lora"), 0], [C.node_id(g, "@checkpoint"), 0])
    C.rewire(g, [C.node_id(g, "@lora"), 1], [C.node_id(g, "@checkpoint"), 1])
    C.remove(g, "@lora")
    C.prune(g)
    C.set_input(g, "@image", "image", C.upload(Path(o.src)))
    C.set_input(g, "@positive", "text", J.POS + style + ", " + o.tags + J.POSE)
    C.set_input(g, "@negative", "text", J.NEG + ", " + J.NEG_EXTRA + (", " + extra_neg if extra_neg else ""))
    C.set_input(g, "@base", "seed", o.seed)
    C.set_input(g, "@base", "denoise", o.denoise)
    # cut-out with BiRefNet, same nodes as the txt2img graph
    t = C.load_workflow("illustrious_txt2img")
    for title in ("@bg_model", "@cutout", "@invert", "@join_alpha", "@save_cutout"):
        nid = C.node_id(t, title)
        g[nid] = t[nid]
    dec = [C.node_id(g, "@decode"), 0]
    g[C.node_id(g, "@cutout")]["inputs"]["image"] = dec
    g[C.node_id(g, "@join_alpha")]["inputs"]["image"] = dec
    out = C.run(g, J.OUT / "_tmp")
    dst.parent.mkdir(parents=True, exist_ok=True)
    out["@save_cutout"][0].replace(dst.with_name(dst.stem + "_cutout.png"))
    out["@save"][0].replace(dst)
    print(dst)


if __name__ == "__main__":
    main()
