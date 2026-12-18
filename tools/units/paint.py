r"""Paint a unit's guide renders (tools/units/guide.py) with FLUX.2 klein 4B, using the unit's approved picture as
the character reference, then cut out the figure with BiRefNet.

    E:\AI\ComfyUI\.venv\Scripts\python.exe tools\units\paint.py GUIDE_DIR REF.png OUT_DIR
        [--guides flat,clay] [--seeds 1,2,3] [--only front_idle,back_cast]

ComfyUI must be running (E:\AI\ComfyUI\start-comfy.bat, http://127.0.0.1:8188). Standard library + Pillow.
klein gets two pictures: image 1 = the guide (pose, body, camera, prop), image 2 = the character (look, face,
clothes, painting style). Output: OUT_DIR\<facing>_<pose>_<guide>_s<seed>.png (cut out, RGBA) and _full.png.
Then run tools/units/check.py to score them against the guide masks and pick the best seed per frame.
"""
import argparse
import json
import os
import sys
import time
import urllib.parse
import urllib.request
import uuid

HOST = os.environ.get("COMFY_HOST", "http://127.0.0.1:8188")
TEXT = {
    "flat": ("Repaint image 1 as the character from image 2. Keep the exact pose, body, camera angle, size and place "
             "in the frame of the simple figure in image 1, and keep the item in her hand where it is. Use the face, "
             "hair, glasses, clothes, colours and soft painted anime style of image 2. Full body seen from above at an "
             "angle, from head to feet, nothing cut off. Plain white background, no shadow on the ground, no effects, "
             "no text."),
}
TEXT["clay"] = TEXT["flat"].replace("the simple figure", "the grey clay figure")


def call(path, data=None, timeout=60):
    req = urllib.request.Request(HOST + path, data=json.dumps(data).encode() if data else None,
                                 headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return r.read()


def busy() -> bool:
    q = json.loads(call("/queue"))
    return bool(q.get("queue_running") or q.get("queue_pending"))


def upload(path):
    b = uuid.uuid4().hex
    body = (f"--{b}\r\nContent-Disposition: form-data; name=\"image\"; filename=\"{os.path.basename(path)}\"\r\n"
            f"Content-Type: image/png\r\n\r\n").encode() + open(path, "rb").read() + \
        f"\r\n--{b}\r\nContent-Disposition: form-data; name=\"overwrite\"\r\n\r\ntrue\r\n--{b}--\r\n".encode()
    req = urllib.request.Request(HOST + "/upload/image", data=body,
                                 headers={"Content-Type": f"multipart/form-data; boundary={b}"})
    return json.loads(urllib.request.urlopen(req).read())["name"]


def run(g):
    pid = json.loads(call("/prompt", {"prompt": g}))["prompt_id"]
    while True:
        hist = json.loads(call(f"/history/{pid}"))
        if pid in hist:
            break
        time.sleep(0.5)
    entry = hist[pid]
    if entry.get("status", {}).get("status_str") == "error":
        raise SystemExit(json.dumps(entry["status"], indent=1)[:4000])
    got = {}
    for nid, node in entry["outputs"].items():
        for img in node.get("images", []):
            q = urllib.parse.urlencode({"filename": img["filename"], "subfolder": img["subfolder"], "type": img["type"]})
            got[nid] = call(f"/view?{q}")
    return got


def graph(guide, ref, text, seed, mp=1.0, steps=4):
    def ref_latent(cond_in, enc):
        return {"class_type": "ReferenceLatent", "inputs": {"conditioning": cond_in, "latent": [enc, 0]}}
    g = {
        "g_load": {"class_type": "LoadImage", "inputs": {"image": guide}},
        "r_load": {"class_type": "LoadImage", "inputs": {"image": ref}},
        "unet": {"class_type": "UNETLoader", "inputs": {"unet_name": "flux-2-klein-4b.safetensors", "weight_dtype": "default"}},
        "clip": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_3_4b.safetensors", "type": "flux2", "device": "default"}},
        "vae": {"class_type": "VAELoader", "inputs": {"vae_name": "flux2-vae.safetensors"}},
        "g_scale": {"class_type": "ImageScaleToTotalPixels", "inputs": {"upscale_method": "lanczos", "megapixels": mp, "resolution_steps": 16, "image": ["g_load", 0]}},
        "r_scale": {"class_type": "ImageScaleToTotalPixels", "inputs": {"upscale_method": "lanczos", "megapixels": 1.0, "resolution_steps": 16, "image": ["r_load", 0]}},
        "size": {"class_type": "GetImageSize", "inputs": {"image": ["g_scale", 0]}},
        "g_enc": {"class_type": "VAEEncode", "inputs": {"pixels": ["g_scale", 0], "vae": ["vae", 0]}},
        "r_enc": {"class_type": "VAEEncode", "inputs": {"pixels": ["r_scale", 0], "vae": ["vae", 0]}},
        "text": {"class_type": "CLIPTextEncode", "inputs": {"text": text, "clip": ["clip", 0]}},
        "zero": {"class_type": "ConditioningZeroOut", "inputs": {"conditioning": ["text", 0]}},
        "pos1": ref_latent(["text", 0], "g_enc"), "neg1": ref_latent(["zero", 0], "g_enc"),
        "pos2": ref_latent(["pos1", 0], "r_enc"), "neg2": ref_latent(["neg1", 0], "r_enc"),
        "empty": {"class_type": "EmptyFlux2LatentImage", "inputs": {"width": ["size", 0], "height": ["size", 1], "batch_size": 1}},
        "sched": {"class_type": "Flux2Scheduler", "inputs": {"steps": steps, "width": ["size", 0], "height": ["size", 1]}},
        "noise": {"class_type": "RandomNoise", "inputs": {"noise_seed": seed}},
        "sampler": {"class_type": "KSamplerSelect", "inputs": {"sampler_name": "euler"}},
        "guide": {"class_type": "CFGGuider", "inputs": {"cfg": 1, "model": ["unet", 0], "positive": ["pos2", 0], "negative": ["neg2", 0]}},
        "go": {"class_type": "SamplerCustomAdvanced", "inputs": {"noise": ["noise", 0], "guider": ["guide", 0], "sampler": ["sampler", 0], "sigmas": ["sched", 0], "latent_image": ["empty", 0]}},
        "dec": {"class_type": "VAEDecode", "inputs": {"samples": ["go", 0], "vae": ["vae", 0]}},
        "save_full": {"class_type": "SaveImage", "inputs": {"images": ["dec", 0], "filename_prefix": "units/full"}},
        "bg_model": {"class_type": "LoadBackgroundRemovalModel", "inputs": {"bg_removal_name": "birefnet.safetensors"}},
        "cut": {"class_type": "RemoveBackground", "inputs": {"bg_removal_model": ["bg_model", 0], "image": ["dec", 0], "resolution": 1024}},
        "inv": {"class_type": "InvertMask", "inputs": {"mask": ["cut", 0]}},
        "join": {"class_type": "JoinImageWithAlpha", "inputs": {"image": ["dec", 0], "alpha": ["inv", 0]}},
        "save_cut": {"class_type": "SaveImage", "inputs": {"images": ["join", 0], "filename_prefix": "units/cut"}},
    }
    return g


def on_white(src, tmp_dir):
    """Guide renders have a clear background; klein wants white."""
    from PIL import Image
    im = Image.open(src).convert("RGBA")
    bg = Image.new("RGBA", im.size, (255, 255, 255, 255))
    bg.alpha_composite(im)
    dst = os.path.join(tmp_dir, "_guide_" + os.path.basename(src))
    bg.convert("RGB").save(dst)
    return dst


def main():
    a = argparse.ArgumentParser()
    a.add_argument("guides_dir")
    a.add_argument("ref")
    a.add_argument("out")
    a.add_argument("--guides", default="flat,clay")
    a.add_argument("--seeds", default="1,2,3")
    a.add_argument("--only", default="")
    o = a.parse_args()
    os.makedirs(o.out, exist_ok=True)
    while busy():
        print("ComfyUI is busy with another job, waiting...", flush=True)
        time.sleep(20)
    anchors = json.load(open(os.path.join(o.guides_dir, "anchors.json")))
    keys = [k for k in anchors["frames"] if not o.only or k in o.only.split(",")]
    ref = upload(o.ref)
    t_all = time.time()
    for key in keys:
        for gname in o.guides.split(","):
            gimg = upload(on_white(os.path.join(o.guides_dir, f"{key}_{gname}.png"), o.out))
            for seed in (int(s) for s in o.seeds.split(",")):
                name = f"{key}_{gname}_s{seed}"
                if os.path.exists(os.path.join(o.out, name + ".png")):
                    continue
                t = time.time()
                got = run(graph(gimg, ref, TEXT[gname], seed))
                open(os.path.join(o.out, name + "_full.png"), "wb").write(got["save_full"])
                open(os.path.join(o.out, name + ".png"), "wb").write(got["save_cut"])
                print(name, f"{time.time() - t:.1f}s", flush=True)
    print(f"done in {time.time() - t_all:.0f}s:", o.out)


if __name__ == "__main__":
    main()
