r"""Make the full 3D model of a unit from its approved picture: klein A-pose pictures (front + back), then a
TRELLIS.2 shape. The model then goes through fit.py (skeleton, colours, guide renders) and paint.py.

    E:\AI\ComfyUI\.venv\Scripts\python.exe tools\units\model.py apose UNIT.json REF.png OUT_DIR [--seeds 1,2,3,4]
        -> OUT_DIR\seeds\front_s<N>.png / back_s<N>.png (cut out) + _full.png.  Pick one of each by eye
           (symmetric, both hands empty and clear of the body, full figure, back arms match the front) and copy
           them to OUT_DIR\front.png and OUT_DIR\back.png.   --back-only: make only the backs (needs front.png).
    E:\AI\ComfyUI\.venv\Scripts\python.exe tools\units\model.py shape OUT_DIR [--seed 1]
        -> OUT_DIR\model.glb from OUT_DIR\front.png (shape only).
    E:\AI\ComfyUI\.venv\Scripts\python.exe tools\units\model.py design UNIT.json STYLE.png OUT_DIR [--seeds 1,2,3,4]
        -> OUT_DIR\design\ref_s<N>.png: first pictures of a unit with no approved picture yet (enemies), painted in
           the style of STYLE.png. Pick one -> OUT_DIR\ref.png and use it as REF for apose.

ComfyUI must be running (http://127.0.0.1:8188), with flux-2-klein-4b, birefnet, trellis_2_int8_convrot,
the trellis_2 shape VAE and dino_v3_L_naf_fp32. Standard library + Pillow.

Licences: TRELLIS.2 is MIT. We only use its SHAPE. Its texture bake needs nvdiffrast (research-only), so the
texture nodes are left out; fit.py colours the model from our own front/back pictures. Never switch this to
Pixal3D or Hunyuan3D (their licences exclude the EU).
"""
from __future__ import annotations

import argparse
import glob
import json
import os
import shutil
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import paint  # noqa: E402  (ComfyUI helpers: call, upload, run, graph, on_white, busy)

COMFY_OUT = os.environ.get("COMFY_OUT", r"E:\AI\ComfyUI\output")

APOSE = ("Full body character turnaround sheet, single figure, FRONT VIEW facing the viewer, standing straight in an "
         "A-pose, both arms held out about 40 degrees from the body, empty open hands, no weapon and nothing held, "
         "feet a little apart, plain white background, flat even light, no shadows, orthographic. {look}. "
         "Same face, hair, clothes and soft anime painted style as the reference picture.")
APOSE_BACK = ("The same character as image 1, same A-pose, same arm and leg positions, same size and place in the "
              "frame, but BACK VIEW, seen from behind: we see the back of her head and hair and the back of her "
              "clothes, her face is not visible. {back} Empty hands, plain white background, flat even light, no "
              "shadows, orthographic, same soft anime painted style.")


DESIGN = ("Paint a NEW character, a different person from the one in image 1, in exactly the same soft anime painted "
          "style, colours of paint, line work and light as image 1: {look}. Full body from head to feet, standing in a "
          "calm ready pose, facing the viewer at a slight angle, single figure, plain white background, no shadow, no "
          "text. A clearly grown adult with adult proportions.")


DESIGN_BEAST = ("Paint a wild ANIMAL, not a person, in exactly the same soft anime painted style, colours of paint, line "
                "work and light as image 1: {look}. Whole animal standing on all four legs, single animal, plain white "
                "background, no shadow, no text, no people.")


def design(o) -> None:
    """Enemies have no approved picture yet: make candidates in the style of a style picture (the raider)."""
    unit = json.load(open(o.unit))
    os.makedirs(os.path.join(o.out, "design"), exist_ok=True)
    while paint.busy():
        print("ComfyUI is busy, waiting...", flush=True)
        time.sleep(20)
    paint.PRONOUN = unit.get("pronoun", "she")
    style = paint.upload(paint.on_white(o.style, o.out))
    for s in (int(x) for x in o.seeds.split(",")):
        name = os.path.join(o.out, "design", f"ref_s{s}")
        if os.path.exists(name + ".png"):
            continue
        text = (DESIGN_BEAST if unit.get("beast") else DESIGN).format(look=unit["look"])
        got = paint.run(paint.graph(style, None, text, s))
        open(name + "_full.png", "wb").write(got["save_full"])
        open(name + ".png", "wb").write(got["save_cut"])
        print("design", s, flush=True)
    print("pick one -> OUT\\ref.png (cut out), then run apose with it as REF")


BEAST = ("{look}. Plain white background, flat even light, no shadows, orthographic, single animal, nothing else in "
         "the picture. Same animal and the same soft anime painted style as the reference picture.")


def strip_props(look: str) -> str:
    """The A-pose has empty hands: drop the 'holding ...' part of the look text (the prop is added in Blender)."""
    for cut in (", holding ", " holding ", ", carrying ", ", with a "):
        if cut in look:
            look = look.split(cut)[0]
    return look


def apose(o) -> None:
    unit = json.load(open(o.unit))
    look = unit.get("apose_look") or strip_props(unit["look"])
    beast = bool(unit.get("beast"))
    paint.PRONOUN = unit.get("pronoun", "she")
    global APOSE_BACK
    if paint.PRONOUN == "he":
        APOSE_BACK = APOSE_BACK.replace("her head and hair", "his head and hair").replace("her clothes, her face", "his clothes, his face")
    seeds_dir = os.path.join(o.out, "seeds")
    os.makedirs(seeds_dir, exist_ok=True)
    while paint.busy():
        print("ComfyUI is busy, waiting...", flush=True)
        time.sleep(20)
    seeds = [int(s) for s in o.seeds.split(",")]
    if not o.back_only:
        ref = paint.upload(paint.on_white(o.ref, seeds_dir))
        for s in seeds:
            name = os.path.join(seeds_dir, f"front_s{s}")
            if os.path.exists(name + ".png"):
                continue
            got = paint.run(paint.graph(ref, None, (BEAST if beast else APOSE).format(look=look), s))
            open(name + "_full.png", "wb").write(got["save_full"])
            open(name + ".png", "wb").write(got["save_cut"])
            print("front", s, flush=True)
    front = os.path.join(o.out, "front.png")
    if beast:   # animals: one side view is enough (beast.py does not project colours)
        print("side views done; pick one -> front.png, then run shape")
        return
    if not os.path.exists(front):
        if o.back_only:
            raise SystemExit("pick a front first: copy seeds/front_sN.png to front.png")
        print("fronts done; pick one -> front.png, then run again with --back-only")
        return
    fimg = paint.upload(paint.on_white(front, seeds_dir))
    back = unit.get("back_look", "")
    back = f"From behind she shows {back}." if back else ""
    for s in seeds:
        name = os.path.join(seeds_dir, f"back_s{s}")
        if os.path.exists(name + ".png"):
            continue
        got = paint.run(paint.graph(fimg, None, APOSE_BACK.format(back=back), s, start=fimg, denoise=0.9))
        open(name + "_full.png", "wb").write(got["save_full"])
        open(name + ".png", "wb").write(got["save_cut"])
        print("back", s, flush=True)


def shape_graph(img: str, seed: int, prefix: str) -> dict:
    """TRELLIS.2 image -> mesh, shape stages only (from ComfyUI's trellis2 template with the texture part removed)."""
    def ks(model, pos, neg, latent, steps, sched="normal", s=seed):
        return {"class_type": "KSampler", "inputs": {"seed": s, "steps": steps, "cfg": 7.5, "sampler_name": "euler",
                "scheduler": sched, "denoise": 1, "model": model, "positive": pos, "negative": neg, "latent_image": latent}}
    return {
        "load": {"class_type": "LoadImage", "inputs": {"image": img}},
        "bgm": {"class_type": "LoadBackgroundRemovalModel", "inputs": {"bg_removal_name": "birefnet.safetensors"}},
        "bg": {"class_type": "RemoveBackground", "inputs": {"bg_removal_model": ["bgm", 0], "image": ["load", 0], "resolution": 1024}},
        "crop": {"class_type": "ImageCropToMask", "inputs": {"width": 1024, "height": 1024, "pad_factor": 1.1, "grow_mask": 0,
                 "background": "#000000", "images": ["load", 0], "masks": ["bg", 0]}},
        "dino": {"class_type": "CLIPVisionLoader", "inputs": {"clip_name": "dino_v3_L_naf_fp32.safetensors"}},
        "cond": {"class_type": "Trellis2Conditioning", "inputs": {"clip_vision_model": ["dino", 0], "image": ["crop", 0]}},
        "unet": {"class_type": "UNETLoader", "inputs": {"unet_name": "trellis_2_int8_convrot.safetensors", "weight_dtype": "default"}},
        "svae": {"class_type": "VAELoader", "inputs": {"vae_name": "trellis_2_shape_vae_bf16.safetensors"}},
        "o1": {"class_type": "CFGOverride", "inputs": {"cfg": 1, "start_percent": 0.667, "end_percent": 1, "model": ["unet", 0]}},
        "r1": {"class_type": "RescaleCFG", "inputs": {"multiplier": 0.7, "model": ["o1", 0]}},
        "m1": {"class_type": "ModelSamplingSD3", "inputs": {"shift": 5, "model": ["r1", 0]}},
        "o2": {"class_type": "CFGOverride", "inputs": {"cfg": 1, "start_percent": 0.769, "end_percent": 1, "model": ["unet", 0]}},
        "m2": {"class_type": "RescaleCFG", "inputs": {"multiplier": 0.5, "model": ["o2", 0]}},
        "empty": {"class_type": "EmptyTrellis2LatentStructure", "inputs": {"batch_size": 1}},
        "k_struct": ks(["m1", 0], ["cond", 0], ["cond", 1], ["empty", 0], 12),
        "voxel": {"class_type": "VaeDecodeStructureTrellis2", "inputs": {"resolution": "32", "samples": ["k_struct", 0], "vae": ["svae", 0]}},
        "shape": {"class_type": "Trellis2ShapeStage", "inputs": {"positive": ["cond", 0], "negative": ["cond", 1], "voxel": ["voxel", 0]}},
        "k_shape": ks(["m2", 0], ["shape", 0], ["shape", 1], ["shape", 2], 20),
        "up": {"class_type": "Trellis2UpsampleStage", "inputs": {"target_resolution": 1536, "positive": ["shape", 0],
               "negative": ["shape", 1], "shape_latent": ["k_shape", 0], "vae": ["svae", 0]}},
        "k_up": ks(["m2", 0], ["up", 0], ["up", 1], ["up", 2], 12, "simple"),
        "mesh": {"class_type": "VaeDecodeShapeTrellis", "inputs": {"samples": ["k_up", 0], "vae": ["svae", 0]}},
        # The raw decode is ~3M faces with holes and crumbs (160 MB), and Blender's automatic weights fail on it,
        # so the arms never bend. Same clean-up as the template: watertight remesh, then decimate.
        "remesh": {"class_type": "RemeshMesh", "inputs": {"resolution": 512, "sign_mode": "solid", "sign_mode.fill": 20,
                   "sign_mode.qef": False, "band": 1, "project_back": 0, "fix_poles": False, "smooth_iters": 20,
                   "drop_small_components": 0.01, "precluster_max_verts": 20000000, "mesh": ["mesh", 0]}},
        "decimate": {"class_type": "DecimateMesh", "inputs": {"target_face_count": 100000, "placement_mode": "midpoint",
                     "mesh": ["remesh", 0]}},
        "file": {"class_type": "MeshToFile3D", "inputs": {"mesh": ["decimate", 0]}},
        "save": {"class_type": "Save3DAdvanced", "inputs": {"filename_prefix": prefix, "viewport_state": "", "width": 1024,
                 "height": 1024, "model_3d": ["file", 0]}},
    }


def shape(o) -> None:
    front = os.path.join(o.out, "front.png")
    while paint.busy():
        print("ComfyUI is busy, waiting...", flush=True)
        time.sleep(20)
    prefix = f"units3d/{os.path.basename(os.path.normpath(o.out))}_{int(time.time())}"
    t = time.time()
    paint.run(shape_graph(paint.upload(paint.on_white(front, o.out)), o.seed, prefix))
    got = sorted(glob.glob(os.path.join(COMFY_OUT, prefix + "*.glb")), key=os.path.getmtime)
    if not got:
        raise SystemExit(f"no .glb found under {COMFY_OUT} for {prefix}")
    shutil.copy(got[-1], os.path.join(o.out, "model.glb"))
    print(f"model.glb in {time.time() - t:.0f}s ->", o.out)


def main() -> None:
    a = argparse.ArgumentParser()
    sub = a.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("apose")
    p.add_argument("unit")
    p.add_argument("ref")
    p.add_argument("out")
    p.add_argument("--seeds", default="1,2,3,4")
    p.add_argument("--back-only", action="store_true")
    d = sub.add_parser("design")
    d.add_argument("unit")
    d.add_argument("style")
    d.add_argument("out")
    d.add_argument("--seeds", default="1,2,3,4")
    s = sub.add_parser("shape")
    s.add_argument("out")
    s.add_argument("--seed", type=int, default=1)
    o = a.parse_args()
    {"apose": apose, "design": design, "shape": shape}[o.cmd](o)


if __name__ == "__main__":
    main()
