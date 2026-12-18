r"""Paint over a castle render in ComfyUI, so it gets the game's painted look but keeps every piece in its place.

    E:\AI\ComfyUI\.venv\Scripts\python.exe tools\castle\paint.py out\castle\test\render_iso.png
        [--mode klein,zimg] [--seeds 1,2] [--denoise 0.45,0.6] [--style concept.png] [--out DIR] [--sheet]

ComfyUI must be running (E:\AI\ComfyUI\start-comfy.bat, http://127.0.0.1:8188). Uses only Python's standard
library; --sheet needs Pillow (ComfyUI's venv has it).

Two ways to paint:
  klein  FLUX.2 klein 4B edit (the Flagship way: klein keeps the picture's layout and changes the look).
         --style adds a second picture whose painting style it copies.
  zimg   Z-Image Turbo image-to-image. --denoise sets how much it may change (0.3 = a light coat, 0.7 = much).
Output: DIR\<render name>_<mode>_s<seed>[_d<denoise>].png, and with --sheet a contact sheet of all of them.
"""
import argparse
import json
import os
import time
import urllib.parse
import urllib.request
import uuid

HOST = os.environ.get("COMFY_HOST", "http://127.0.0.1:8188")

LOOK = ("a soft gouache painting with visible brush strokes, painterly fantasy strategy game art, warm morning light, "
        "rich but gentle colours, hand-painted stone walls, cobblestones, tiled roofs and grass texture")
KLEIN_TEXT = ("Repaint this 3D render as " + LOOK + ". Keep every wall, tower, gate, building, roof, road, tree and "
              "the well exactly where it is, with the same shape, size and colour. Add small painted details like "
              "moss, worn stones, roof tiles, flower pots and crates, but do not add or remove buildings.")
KLEIN_STYLE_TEXT = ("Repaint image 1 in the painting style of image 2: " + LOOK + ". Keep every wall, tower, gate, "
                    "building, road, tree and the well of image 1 exactly where it is, with the same shape and size. "
                    "Do not add or remove buildings.")
ZIMG_TEXT = ("A walled medieval castle seen from above like a strategy game map, " + LOOK +
             ". Stone walls with round towers, a gatehouse, a big keep, houses with red and slate roofs, a bank "
             "with a golden roof, a chapel, cobble roads and a square with a well, empty building plots. No text.")


def call(path, data=None):
    req = urllib.request.Request(HOST + path, data=json.dumps(data).encode() if data else None,
                                 headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req) as r:
        return r.read()


def upload(path):
    b = uuid.uuid4().hex
    body = (f"--{b}\r\nContent-Disposition: form-data; name=\"image\"; filename=\"{os.path.basename(path)}\"\r\n"
            f"Content-Type: image/png\r\n\r\n").encode() + open(path, "rb").read() + \
        f"\r\n--{b}\r\nContent-Disposition: form-data; name=\"overwrite\"\r\n\r\ntrue\r\n--{b}--\r\n".encode()
    req = urllib.request.Request(HOST + "/upload/image", data=body,
                                 headers={"Content-Type": f"multipart/form-data; boundary={b}"})
    return json.loads(urllib.request.urlopen(req).read())["name"]


def run(g, out_dir, name):
    pid = json.loads(call("/prompt", {"prompt": g}))["prompt_id"]
    while True:
        hist = json.loads(call(f"/history/{pid}"))
        if pid in hist:
            break
        time.sleep(1)
    entry = hist[pid]
    if entry.get("status", {}).get("status_str") == "error":
        raise SystemExit(json.dumps(entry["status"], indent=1))
    for node in entry["outputs"].values():
        for img in node.get("images", []):
            q = urllib.parse.urlencode({"filename": img["filename"], "subfolder": img["subfolder"], "type": img["type"]})
            dst = os.path.join(out_dir, name + ".png")
            with open(dst, "wb") as f:
                f.write(call(f"/view?{q}"))
            return dst


def klein_graph(img, style, text, seed, mp, steps=4):
    g = {
        "load": {"class_type": "LoadImage", "inputs": {"image": img}},
        "unet": {"class_type": "UNETLoader", "inputs": {"unet_name": "flux-2-klein-4b.safetensors", "weight_dtype": "default"}},
        "clip": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_3_4b.safetensors", "type": "flux2", "device": "default"}},
        "vae": {"class_type": "VAELoader", "inputs": {"vae_name": "flux2-vae.safetensors"}},
        "scale": {"class_type": "ImageScaleToTotalPixels", "inputs": {"upscale_method": "lanczos", "megapixels": mp, "resolution_steps": 16, "image": ["load", 0]}},
        "size": {"class_type": "GetImageSize", "inputs": {"image": ["scale", 0]}},
        "enc": {"class_type": "VAEEncode", "inputs": {"pixels": ["scale", 0], "vae": ["vae", 0]}},
        "text": {"class_type": "CLIPTextEncode", "inputs": {"text": text, "clip": ["clip", 0]}},
        "zero": {"class_type": "ConditioningZeroOut", "inputs": {"conditioning": ["text", 0]}},
        "pos": {"class_type": "ReferenceLatent", "inputs": {"conditioning": ["text", 0], "latent": ["enc", 0]}},
        "neg": {"class_type": "ReferenceLatent", "inputs": {"conditioning": ["zero", 0], "latent": ["enc", 0]}},
        "empty": {"class_type": "EmptyFlux2LatentImage", "inputs": {"width": ["size", 0], "height": ["size", 1], "batch_size": 1}},
        "sched": {"class_type": "Flux2Scheduler", "inputs": {"steps": steps, "width": ["size", 0], "height": ["size", 1]}},
        "noise": {"class_type": "RandomNoise", "inputs": {"noise_seed": seed}},
        "sampler": {"class_type": "KSamplerSelect", "inputs": {"sampler_name": "euler"}},
        "guide": {"class_type": "CFGGuider", "inputs": {"cfg": 1, "model": ["unet", 0], "positive": ["pos", 0], "negative": ["neg", 0]}},
        "go": {"class_type": "SamplerCustomAdvanced", "inputs": {"noise": ["noise", 0], "guider": ["guide", 0], "sampler": ["sampler", 0], "sigmas": ["sched", 0], "latent_image": ["empty", 0]}},
        "dec": {"class_type": "VAEDecode", "inputs": {"samples": ["go", 0], "vae": ["vae", 0]}},
        "save": {"class_type": "SaveImage", "inputs": {"images": ["dec", 0], "filename_prefix": "castle_paint"}},
    }
    if style:
        g["load2"] = {"class_type": "LoadImage", "inputs": {"image": style}}
        g["scale2"] = {"class_type": "ImageScaleToTotalPixels", "inputs": {"upscale_method": "lanczos", "megapixels": 1.0, "resolution_steps": 16, "image": ["load2", 0]}}
        g["enc2"] = {"class_type": "VAEEncode", "inputs": {"pixels": ["scale2", 0], "vae": ["vae", 0]}}
        g["pos2"] = {"class_type": "ReferenceLatent", "inputs": {"conditioning": ["pos", 0], "latent": ["enc2", 0]}}
        g["neg2"] = {"class_type": "ReferenceLatent", "inputs": {"conditioning": ["neg", 0], "latent": ["enc2", 0]}}
        g["guide"]["inputs"]["positive"] = ["pos2", 0]
        g["guide"]["inputs"]["negative"] = ["neg2", 0]
    return g


def zimg_graph(img, text, seed, denoise, mp, steps=8):
    return {
        "load": {"class_type": "LoadImage", "inputs": {"image": img}},
        "unet": {"class_type": "UNETLoader", "inputs": {"unet_name": "z_image_turbo_bf16.safetensors", "weight_dtype": "default"}},
        "clip": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_3_4b.safetensors", "type": "lumina2", "device": "default"}},
        "vae": {"class_type": "VAELoader", "inputs": {"vae_name": "ae.safetensors"}},
        "shift": {"class_type": "ModelSamplingAuraFlow", "inputs": {"model": ["unet", 0], "shift": 3}},
        "scale": {"class_type": "ImageScaleToTotalPixels", "inputs": {"upscale_method": "lanczos", "megapixels": mp, "resolution_steps": 16, "image": ["load", 0]}},
        "enc": {"class_type": "VAEEncode", "inputs": {"pixels": ["scale", 0], "vae": ["vae", 0]}},
        "text": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["clip", 0], "text": text}},
        "zero": {"class_type": "ConditioningZeroOut", "inputs": {"conditioning": ["text", 0]}},
        "ks": {"class_type": "KSampler", "inputs": {"model": ["shift", 0], "positive": ["text", 0], "negative": ["zero", 0],
               "latent_image": ["enc", 0], "seed": seed, "steps": steps, "cfg": 1, "sampler_name": "res_multistep",
               "scheduler": "simple", "denoise": denoise}},
        "dec": {"class_type": "VAEDecode", "inputs": {"samples": ["ks", 0], "vae": ["vae", 0]}},
        "save": {"class_type": "SaveImage", "inputs": {"images": ["dec", 0], "filename_prefix": "castle_paint"}},
    }


def sheet(paths, dst, cols=2, w=800):
    from PIL import Image, ImageDraw
    ims = [Image.open(p).convert("RGB") for p in paths]
    h = int(w * ims[0].height / ims[0].width)
    rows = (len(ims) + cols - 1) // cols
    s = Image.new("RGB", (cols * w, rows * (h + 24)), (30, 26, 22))
    d = ImageDraw.Draw(s)
    for i, (p, im) in enumerate(zip(paths, ims)):
        x, y = (i % cols) * w, (i // cols) * (h + 24)
        s.paste(im.resize((w, h)), (x, y + 24))
        d.text((x + 6, y + 6), os.path.basename(p), fill=(240, 230, 210))
    s.save(dst, quality=88)


def main():
    a = argparse.ArgumentParser()
    a.add_argument("render", nargs="+")
    a.add_argument("--mode", default="klein,zimg")
    a.add_argument("--seeds", default="1,2")
    a.add_argument("--denoise", default="0.45,0.6")
    a.add_argument("--style")
    a.add_argument("--prompt", help="use this text instead of the built-in one (both modes)")
    a.add_argument("--mp", type=float, default=1.44, help="output size in megapixels (1.44 = 1600x900)")
    a.add_argument("--out")
    a.add_argument("--sheet", action="store_true")
    o = a.parse_args()
    seeds = [int(s) for s in o.seeds.split(",")]
    made = []
    for render in o.render:
        out = o.out or os.path.join(os.path.dirname(os.path.abspath(render)), "paint")
        os.makedirs(out, exist_ok=True)
        img = upload(render)
        style = upload(o.style) if o.style else None
        base = os.path.splitext(os.path.basename(render))[0]
        for mode in o.mode.split(","):
            for s in seeds:
                t = time.time()
                if mode == "klein":
                    g = klein_graph(img, style, o.prompt or (KLEIN_STYLE_TEXT if style else KLEIN_TEXT), s, o.mp)
                    made.append(run(g, out, f"{base}_klein{'_style' if style else ''}_s{s}"))
                    print(made[-1], f"{time.time() - t:.1f}s", flush=True)
                elif mode == "zimg":
                    for dn in (float(x) for x in o.denoise.split(",")):
                        t = time.time()
                        made.append(run(zimg_graph(img, o.prompt or ZIMG_TEXT, s, dn, o.mp), out, f"{base}_zimg_s{s}_d{dn:g}"))
                        print(made[-1], f"{time.time() - t:.1f}s", flush=True)
                else:
                    raise SystemExit(f"unknown mode {mode}")
        if o.sheet and made:
            dst = os.path.join(out, f"sheet_{base}.jpg")
            sheet([render] + [m for m in made if os.path.basename(m).startswith(base)], dst)
            print("sheet:", dst)


if __name__ == "__main__":
    main()
