r"""Image to 3D shape template with TRELLIS.2 on the local ComfyUI (concept-to-blender step 3).

  <comfy python> tools/art/template3d.py STUDIO.png NAME [--seed 42] [--faces 80000] [--tex 2048]

The GLB is a shape reference for the Blender build script, never a game asset (Flagship lesson: TRELLIS meshes
are lumpy and badly topologised; the clean model is built in Blender beside it). It is copied to
<paths.out>/template3d/<NAME>/<NAME>.glb with a provenance sidecar. Give it one clean studio image from
edit.py ... studio: three-quarter view from the front and above, plain grey background, whole object visible.

Graph: tools/comfy/workflows/trellis2.json, the built-in template 3d_pixal3d_trellis2_image_to_model exported in
API format; the Pixal3D branch is cut out here (as in Flagship's trellis_gen.py).
"""
from __future__ import annotations

import argparse
import shutil
import sys
import tempfile
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from comfy import client as C  # noqa: E402
from common.config import CFG, out_dir  # noqa: E402
from common.provenance import record, sha256, sidecar  # noqa: E402


def build(img: str, seed: int, faces: int, tex: int, prefix: str) -> C.Graph:
    g = C.load_workflow("trellis2")
    direct = {"314": ["299", 0], "315": ["299", 1], "318": ["40", 0]}   # switches -> the TRELLIS.2 side
    for n in g.values():
        for k, v in n["inputs"].items():
            if isinstance(v, list) and v and v[0] in direct:
                n["inputs"][k] = direct[v[0]]
    for k in ["314", "315", "316", "318", "319", "298", "242", "56", "55"]:
        g.pop(k, None)
    g["122"]["inputs"]["image"] = img
    for k in ["3", "12", "18", "23"]:
        g[k]["inputs"]["seed"] = seed + int(k)
    g["186"]["inputs"]["target_face_count"] = faces
    g["288"]["inputs"]["value"] = tex
    g["322"]["inputs"]["filename_prefix"] = "3d/" + prefix
    return g


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("image")
    ap.add_argument("name")
    ap.add_argument("--seed", type=int, default=42)
    ap.add_argument("--faces", type=int, default=80000)
    ap.add_argument("--tex", type=int, default=2048)
    o = ap.parse_args()
    src = Path(o.image).resolve()
    comfy_out = Path(CFG["comfy"]["root"]) / "output" / "3d"
    before = set(comfy_out.glob("*")) if comfy_out.exists() else set()
    t0 = time.time()
    g = build(C.upload(src), o.seed, o.faces, o.tex, o.name)
    C.run(g, Path(tempfile.gettempdir()) / "trellis_previews")
    new = sorted(set(comfy_out.glob("*")) - before) if comfy_out.exists() else []
    glbs = [p for p in new if p.suffix.lower() == ".glb"]
    if not glbs:
        raise SystemExit(f"no GLB appeared in {comfy_out} (is [comfy].root right in pipeline.toml?)")
    dest = out_dir("template3d", o.name) / f"{o.name}.glb"
    shutil.copy2(glbs[-1], dest)
    record({"tool": "template3d.py", "name": o.name, "workflow": "trellis2", "graph_sha": C.graph_hash(g), "seed": o.seed,
            "faces": o.faces, "tex": o.tex, "model": CFG["comfy"]["models"]["trellis"],
            "parent": {"path": str(src), "sha256": sha256(src), "provenance": sidecar(src)}}, [dest])
    print(f"{dest}  {time.time() - t0:.0f}s")


if __name__ == "__main__":
    main()
