"""Waist-up talk plates for the heroines, painted in the same gouache style as the fight units (review R1-ART-A5/A6).

    PY tools/units/plate.py UNIT REF OUT [--seeds 1,2,3,4] [--faces]

UNIT  tools/units/units/<id>.json (its "look" text says who she is)
REF   her approved picture: the painted fight frame game/art/units/<id>/front_idle.png works best, because it
      carries both her look and the unit style (one look across the game)
OUT   folder; writes plate_s<seed>.png (cut-out) and plate_s<seed>_full.png

--faces: after you copy the best plate to OUT/plate.png, paints the expression set from it (same pose and
framing, only the face changes) as OUT/plate_<face>.png. Mouth shapes for talking come from the puppet tools.
"""
import argparse
import json
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
import paint  # noqa: E402  (ComfyUI helpers and the klein graph)

W, H = 832, 1216
PLATE = ("Paint the character from image 2 as a waist-up portrait for a visual novel talk scene: {look}. "
         "She stands turned a little to the side and looks at the viewer, shoulders and both arms in the picture, "
         "cut at the hips. Same face, hair, clothes and colours as image 2, in the same soft gouache painted anime "
         "style with clean ink lines, warm soft light. Clearly a grown woman. Calm, friendly face. Plain light "
         "background, no text, no frame.")
FACES = {
    "smile": "a warm happy smile",
    "laugh": "laughing with her eyes closed",
    "shy": "a shy embarrassed smile, a light blush, eyes looking aside",
    "sad": "a sad face, eyebrows raised in the middle, mouth closed",
    "angry": "an angry frown, eyebrows down",
    "surprised": "a surprised face, eyes wide, small open mouth",
}
FACE = ("Change only her face in image 1 to {face}. Keep everything else exactly: pose, hair, clothes, framing, "
        "colours, painted style and background.")


def blank(path):
    Image.new("RGB", (W, H), (244, 240, 232)).save(path)
    return path


def main():
    a = argparse.ArgumentParser()
    a.add_argument("unit")
    a.add_argument("ref")
    a.add_argument("out")
    a.add_argument("--seeds", default="1,2,3,4")
    a.add_argument("--faces", action="store_true")
    o = a.parse_args()
    os.makedirs(o.out, exist_ok=True)
    unit = json.load(open(o.unit))
    paint.PRONOUN = unit.get("pronoun", "she")
    ref = paint.upload(o.ref)
    if o.faces:
        base = paint.upload(os.path.join(o.out, "plate.png"))
        for name, face in FACES.items():
            got = paint.run(paint.graph(base, ref, FACE.format(face=face), 1, start=base, denoise=0.55))
            open(os.path.join(o.out, f"plate_{name}.png"), "wb").write(got["save_cut"])
            print(name, flush=True)
        return
    canvas = paint.upload(blank(os.path.join(o.out, "_canvas.png")))
    text = PLATE.format(look=unit["look"])
    for s in (int(x) for x in o.seeds.split(",")):
        got = paint.run(paint.graph(canvas, ref, text, s, mp=1.0))
        open(os.path.join(o.out, f"plate_s{s}_full.png"), "wb").write(got["save_full"])
        open(os.path.join(o.out, f"plate_s{s}.png"), "wb").write(got["save_cut"])
        print("seed", s, flush=True)


if __name__ == "__main__":
    main()
