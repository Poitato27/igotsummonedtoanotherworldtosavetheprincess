r"""Fight animation test (17 Dec 2026): key poses for 2 heroines and 1 raider, cut out, small enough to commit.

  E:\AI\ComfyUI\.venv\Scripts\python.exe staging/anim_test/make_poses.py

Bases are the round 2 sprites (E:\AI\out\princess\look\r2_sprites\<id>_full.png; made by look_mock.py sprites
if missing). Each pose is a FLUX.2 klein edit of the base ("same character, new pose"), then a birefnet cutout.
Full-size results: E:\AI\out\princess\anim_test\. Small copies (480 px tall) for the Godot test:
staging/anim_test/frames/<id>/<pose>_<n>.png, plus the r3 field plate as frames/field.png.
Mood test only, nothing here goes into the game. Skips files that already exist.
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "look"))
import look_jobs as L  # noqa: E402

C = L.C
from PIL import Image  # noqa: E402

OUT = L.OUT.parent / "anim_test"
SMALL = Path(__file__).resolve().parent / "frames"
SEEDS = [101, 202, 303, 404]
KEEP = ("Keep the exact same character: same face, hair, outfit, armor, colors and anime painting style. "
        "Full body from head to feet, same size in the frame, plain white background, no effects, no text. "
        "Change only the pose: ")
POSES = {
    "isolde": {
        "windup": "she raises her longsword high above her head with both hands, ready to strike, weight on the back foot.",
        "strike": "she swings her longsword in a wide forward slash, body twisted into the swing, lunging forward on her front foot.",
        "hurt": "she recoils backwards from a hit, flinching, eyes squeezed shut, sword arm lowered, leaning back.",
    },
    "maren": {
        "windup": "she holds her open spellbook up and raises her free hand high above her head, gathering power.",
        "cast": "she thrusts her free hand straight forward with fingers spread, as if hurling a spell, robes swept back, spellbook in the other hand.",
        "hurt": "she recoils backwards from a hit, flinching, eyes squeezed shut, arms pulled in, leaning back.",
    },
    "raider": {
        "windup": "he raises his axe high above his head, ready to chop, shield held low.",
        "strike": "he chops his axe down hard in front of him, leaning forward into the blow.",
        "hurt": "he staggers backwards from a hit, flinching, shield arm thrown out, leaning back.",
    },
}


def with_cutout(g: dict) -> dict:
    """Adds birefnet cutout nodes after the klein decode."""
    dec = C.node_id(g, "VAE Decode")
    g["900"] = {"class_type": "LoadBackgroundRemovalModel", "inputs": {"bg_removal_name": "birefnet.safetensors"}, "_meta": {"title": "@bg_model"}}
    g["901"] = {"class_type": "RemoveBackground", "inputs": {"bg_removal_model": ["900", 0], "image": [dec, 0], "resolution": 1024}, "_meta": {"title": "@cutout"}}
    g["902"] = {"class_type": "InvertMask", "inputs": {"mask": ["901", 0]}, "_meta": {"title": "@invert"}}
    g["903"] = {"class_type": "JoinImageWithAlpha", "inputs": {"image": [dec, 0], "alpha": ["902", 0]}, "_meta": {"title": "@join_alpha"}}
    g["904"] = {"class_type": "SaveImage", "inputs": {"images": ["903", 0], "filename_prefix": "princess/anim_cut"}, "_meta": {"title": "@save_cutout"}}
    return g


def small(src: Path, dst: Path, h: int = 480) -> None:
    im = Image.open(src).convert("RGBA")
    bbox = im.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
    if bbox:  # keep full height of the canvas so feet stay on one line; trim sides only
        im = im.crop((max(0, bbox[0] - 8), 0, min(im.width, bbox[2] + 8), im.height))
    im = im.resize((max(1, round(im.width * h / im.height)), h), Image.LANCZOS)
    dst.parent.mkdir(parents=True, exist_ok=True)
    im.save(dst)


def main() -> None:
    spr = L.OUT / "r2_sprites"
    if not all((spr / f"{k}_full.png").exists() for k in POSES):
        import look_mock
        look_mock.sprites()
    for k, poses in POSES.items():
        small(spr / f"{k}.png", SMALL / k / "idle_0.png")
        ref = C.upload(spr / f"{k}_full.png")
        for pose, text in poses.items():
            for i, seed in enumerate(SEEDS):
                dst = OUT / k / f"{pose}_{i}.png"
                if not dst.exists():
                    g = with_cutout(C.load_workflow("klein_edit"))
                    C.set_input(g, "@image", "image", ref)
                    C.set_input(g, "@positive", "text", KEEP + text)
                    C.set_input(g, "@seed", "noise_seed", seed)
                    out = C.run(g, OUT / "_tmp")
                    dst.parent.mkdir(parents=True, exist_ok=True)
                    out["@save_cutout"][0].replace(dst)
                    out["@save"][0].replace(OUT / k / f"{pose}_{i}_full.png")
                    print("pose", k, pose, i, flush=True)
                small(dst, SMALL / k / f"{pose}_{i}.png")
    plate = L.OUT / "r3_plate"
    p = next(iter(sorted(plate.glob("flip_clear_6503*.png"))), None) or next(iter(sorted(plate.glob("flip_clear_*.png"))))
    Image.open(p).convert("RGB").resize((1280, 800), Image.LANCZOS).save(SMALL / "field.png")
    print("done:", SMALL)


if __name__ == "__main__":
    main()
