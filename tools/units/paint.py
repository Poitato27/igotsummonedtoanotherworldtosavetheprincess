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
             "in the frame of the simple figure in image 1, and keep the item in her hand where it is. Do not add any weapon or item that image 1 does not show. Use the face, "
             "hair, clothes, colours and soft painted anime style of image 2. Full body seen from above at an "
             "angle, from head to feet, nothing cut off. Plain white background, no shadow on the ground, no effects, "
             "no text."),
}
TEXT["clay"] = TEXT["flat"].replace("the simple figure", "the grey clay figure")
TEXT["shade"] = TEXT["flat"]
BACK_TEXT = ("Repaint image 1 as the character from image 2, SEEN FROM BEHIND. We look at her back: we see the back "
             "of her head, her hair and the back of her clothes. Her face is NOT visible, she "
             "looks away from us, into the picture. Keep the exact pose, arm positions, camera angle from above, size "
             "and place in the frame of the simple figure in image 1, and keep the item in her hand (book, sword, bow...) exactly where it is. Do not add any weapon or item that image 1 does not show. Use "
             "the hair, clothes, colours and soft painted anime style of image 2.{back} Full body from head to feet. "
             "Plain white background, no shadow, no effects, no text.")
BACK_LOOK = ""
LOOK_TEXT = ("Repaint this simple 3D figure as a finished soft painted anime game character: {look}. Keep the exact "
             "pose, arm and leg positions, which way the body and head face, camera angle from above, size and place "
             "in the frame. Keep the item in her hand. Full body from head to feet. Plain white background, no "
             "shadow, no effects, no text.")
FIX_TEXT = ("Make the woman in image 1 look exactly like the character in image 2: same face, hair, clothes, "
            "colours and soft painted anime style. Keep the pose, which way she faces, camera angle and size of "
            "image 1 exactly. Plain white background, no text.")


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


def graph(guide, ref, text, seed, mp=1.0, steps=4, start=None, denoise=1.0):
    """klein edit. ref=None: guide only. start: picture to start from (image-to-image) with `denoise` (0..1)."""
    text = pronoun(text)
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
    if ref is None:
        for k in ("r_load", "r_scale", "r_enc", "pos2", "neg2"):
            g.pop(k)
        g["guide"]["inputs"]["positive"] = ["pos1", 0]
        g["guide"]["inputs"]["negative"] = ["neg1", 0]
    if start is not None:
        g["s_load"] = {"class_type": "LoadImage", "inputs": {"image": start}}
        g["s_scale"] = {"class_type": "ImageScale", "inputs": {"image": ["s_load", 0], "upscale_method": "lanczos",
                        "width": ["size", 0], "height": ["size", 1], "crop": "disabled"}}
        g["s_enc"] = {"class_type": "VAEEncode", "inputs": {"pixels": ["s_scale", 0], "vae": ["vae", 0]}}
        g["sched"]["inputs"]["steps"] = 8
        g["split"] = {"class_type": "SplitSigmasDenoise", "inputs": {"sigmas": ["sched", 0], "denoise": denoise}}
        g["go"]["inputs"]["sigmas"] = ["split", 1]
        g["go"]["inputs"]["latent_image"] = ["s_enc", 0]
    return g


HE = {"her back": "his back", "her head": "his head", "her hair": "his hair", "her clothes": "his clothes",
      "her hand": "his hand", "Her face": "His face", "she looks": "he looks", "she faces": "he faces",
      "she shows": "he shows", "The woman": "The man", "the woman": "the man"}


IT = {"her back": "its back", "her head": "its head", "her hair": "its fur", "her clothes": "its body",
      "her hand": "its mouth", "Her face": "Its face", "she looks": "it looks", "she faces": "it faces",
      "she shows": "it shows", "The woman": "The animal", "the woman": "the animal"}


def pronoun(text: str) -> str:
    """Unit files with "pronoun": "he" (most enemies) or "it" (animals) get he/his or it/its in every prompt."""
    swap = HE if PRONOUN == "he" else IT if PRONOUN == "it" else {}
    for a, b in swap.items():
        text = text.replace(a, b)
    return text


PRONOUN = "she"


def paint_one(method, gimg, ref, look, seed, out, name):
    """Methods:
      ref      klein with two pictures (guide + character). Tends to copy the character picture's pose.
      text     klein with the guide only + a text description of the character.
      i2iNN    two pictures, but start from the guide itself with denoise 0.NN (keeps more of the pose).
      twoNN    'text' first, then i2iNN from that result with the character picture (fixes face/clothes).
      cNNrMM   i2iNN from the guide, then a second i2iMM pass from that result (adds detail, keeps the pose).
    """
    if method.startswith("c") and "r" in method:
        a, b = method[1:].split("r")
        step1 = os.path.join(out, name.replace(method, f"i2i{a}") + "_full.png")
        if not os.path.exists(step1):
            got = run(graph(gimg, ref, TEXT["flat"], seed, start=gimg, denoise=int(a) / 100))
            open(step1, "wb").write(got["save_full"])
        s1 = upload(step1)
        return run(graph(s1, ref, FIX_TEXT, seed + 1000, start=s1, denoise=int(b) / 100))
    if method == "ref":
        return run(graph(gimg, ref, TEXT["flat"], seed))
    if method == "text":
        return run(graph(gimg, None, LOOK_TEXT.format(look=look), seed))
    if method.startswith("i2i"):
        back = f" From behind she shows: {BACK_LOOK}." if BACK_LOOK else ""
        text = BACK_TEXT.format(back=back) if name.startswith("back_") else TEXT["flat"]
        return run(graph(gimg, ref, text, seed, start=gimg, denoise=int(method[3:]) / 100))
    if method.startswith("two"):
        step1 = os.path.join(out, name.replace(method, "text") + "_full.png")
        if not os.path.exists(step1):
            got = run(graph(gimg, None, LOOK_TEXT.format(look=look), seed))
            open(step1, "wb").write(got["save_full"])
        s1 = upload(step1)
        return run(graph(s1, ref, FIX_TEXT, seed, start=s1, denoise=int(method[3:]) / 100))
    raise SystemExit(f"unknown method {method}")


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
    a.add_argument("--methods", default="ref", help="comma list: ref, text, i2iNN, twoNN (see paint_one)")
    o = a.parse_args()
    os.makedirs(o.out, exist_ok=True)
    while busy():
        print("ComfyUI is busy with another job, waiting...", flush=True)
        time.sleep(20)
    anchors = json.load(open(os.path.join(o.guides_dir, "anchors.json")))
    keys = [k for k in anchors["frames"] if not o.only or k in o.only.split(",")]
    ref = upload(o.ref)
    look = anchors.get("look", "a fantasy character")
    global BACK_LOOK
    BACK_LOOK = anchors.get("back_look", "")
    global PRONOUN, TEXT, BACK_TEXT
    PRONOUN = anchors.get("pronoun", "she")
    if not anchors.get("has_prop", True):
        # nothing in the hands: naming items ("book, sword...") makes the painter invent a book
        BACK_TEXT = BACK_TEXT.replace(", and keep the item in her hand (book, sword, bow...) exactly where it is", ", with EMPTY hands, holding nothing")
        TEXT = {k: v.replace(", and keep the item in her hand where it is", ", with EMPTY hands, holding nothing") for k, v in TEXT.items()}
    t_all = time.time()
    for key in keys:
        for gname in o.guides.split(","):
            gimg = upload(on_white(os.path.join(o.guides_dir, f"{key}_{gname}.png"), o.out))
            for method, seed in ((m, int(s)) for m in o.methods.split(",") for s in o.seeds.split(",")):
                tag = gname if method == "ref" else f"{gname}{method}"
                name = f"{key}_{tag}_s{seed}"
                if os.path.exists(os.path.join(o.out, name + ".png")):
                    continue
                t = time.time()
                got = paint_one(method, gimg, ref, look, seed, o.out, name) if method != "ref" else \
                    run(graph(gimg, ref, TEXT[gname], seed))
                open(os.path.join(o.out, name + "_full.png"), "wb").write(got["save_full"])
                open(os.path.join(o.out, name + ".png"), "wb").write(got["save_cut"])
                print(name, f"{time.time() - t:.1f}s", flush=True)
    print(f"done in {time.time() - t_all:.0f}s:", o.out)


if __name__ == "__main__":
    main()
