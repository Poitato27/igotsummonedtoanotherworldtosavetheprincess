r"""Checks the link between this repo and the local ComfyUI: server up, every model in pipeline.toml installed,
every node the workflows use available. Run it first on a new machine or after updating ComfyUI.

  <comfy python> tools/comfy/doctor.py
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from comfy import client as C  # noqa: E402
from common.config import CFG  # noqa: E402

# (pipeline.toml models key, loader class, loader input)
MODELS = [
    ("checkpoint", "CheckpointLoaderSimple", "ckpt_name"),
    ("background_removal", "LoadBackgroundRemovalModel", "bg_removal_name"),
    ("upscaler", "UpscaleModelLoader", "model_name"),
    ("klein_unet", "UNETLoader", "unet_name"),
    ("zimage_unet", "UNETLoader", "unet_name"),
    ("trellis", "UNETLoader", "unet_name"),
    ("klein_text", "CLIPLoader", "clip_name"),
    ("klein_vae", "VAELoader", "vae_name"),
    ("zimage_vae", "VAELoader", "vae_name"),
]


def main() -> int:
    problems = 0
    info = C.system_info()
    if not info:
        print(f"FAIL  ComfyUI not reachable at {C.host()}. Start it: {CFG['comfy'].get('start')}")
        return 1
    print(f"ok    ComfyUI {info.get('comfyui')} on {info.get('gpu')} at {C.host()}")
    all_nodes = set(C.get_json("/object_info").keys())
    for key, cls, inp in MODELS:
        want = CFG["comfy"]["models"].get(key)
        have = C.choices(cls, inp) if cls in all_nodes else []
        if want in have:
            print(f"ok    {key}: {want}")
        else:
            problems += 1
            print(f"FAIL  {key}: {want} not offered by {cls}.{inp} (installed: {', '.join(have[:8]) or 'none'})")
    loras = C.choices("LoraLoader", "lora_name")
    print(f"info  LoRAs installed: {', '.join(loras) or 'none yet (companion LoRAs: docs/pipelines/characters.md)'}")
    wf_dir = C.WORKFLOWS
    for p in sorted(wf_dir.glob("*.json")):
        g = json.loads(p.read_text(encoding="utf-8"))
        g.pop("_about", None)
        missing = sorted({n["class_type"] for n in g.values() if n["class_type"] not in all_nodes})
        if missing:
            problems += 1
            print(f"FAIL  workflow {p.name}: nodes not in this ComfyUI: {', '.join(missing)}")
        else:
            print(f"ok    workflow {p.name}")
    print("all good" if not problems else f"{problems} problem(s)")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
