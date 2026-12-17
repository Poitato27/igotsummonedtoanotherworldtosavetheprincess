"""L1 stand-in art, made in the cloud from art already in the repo / project files (no ComfyUI).
  pip install rembg onnxruntime opencv-python-headless
  python3 make_sprites.py          -> ../a/u_*.png (fight stand-ins), ../a/card_*.jpg (shop card crops),
                                      ../a/raider.png, ../a/talk_isolde.png
Fight stand-ins are cut from staging/look/sheets/chars.jpg (round 1 concept sheet) with BiRefNet.
They are stand-ins only: real fight puppets come in L2/L4."""
import sys, pathlib
import numpy as np, cv2
from PIL import Image, ImageFilter
from rembg import remove, new_session

ROOT = pathlib.Path(__file__).resolve().parents[4]
A = pathlib.Path(__file__).resolve().parent.parent / "a"
PF = pathlib.Path("/mnt/project-files")
S = new_session("birefnet-general-lite")

def cut(img, thr=140):
    m = np.array(remove(img, session=S, only_mask=True)); b = (m > thr).astype(np.uint8)
    _, lab, st, _ = cv2.connectedComponentsWithStats(b); b = (lab == 1 + np.argmax(st[1:, 4])).astype(np.uint8)
    b = cv2.erode(b, np.ones((3, 3), np.uint8)); a = cv2.GaussianBlur(b * 255, (3, 3), 0)
    o = Image.fromarray(np.dstack([np.array(img.convert("RGB")), a])); return o.crop(o.getbbox())

sheet = Image.open(ROOT / "staging/look/sheets/chars.jpg").convert("RGB")
def tile(r, c): x = 6 + c * 306; y = 46 + r * 466; return sheet.crop((x + 3, y + 3, x + 297, y + 435))
PICK = {"isolde": (0, 0), "maren": (0, 3), "greta": (1, 0), "elodie": (1, 4), "sera": (2, 0), "wren": (2, 3), "kes": (3, 1), "astrid": (3, 3)}
CARD = {"isolde": (0, 1), "maren": (0, 4), "greta": (1, 1), "elodie": (1, 3), "sera": (2, 1), "wren": (2, 4), "kes": (3, 0), "astrid": (3, 4)}
for n, rc in PICK.items():
    s = cut(tile(*rc)); s = s.resize((round(s.width * 300 / s.height), 300), Image.LANCZOS); s.save(A / f"u_{n}.png")
for n, rc in CARD.items():
    t = tile(*rc); t.crop((40, 0, 254, 180)).resize((264, 222), Image.LANCZOS).save(A / f"card_{n}.jpg", quality=90)
# raider: cut from the round 3 field render, 3x up
im = Image.open(PF / "r3_flip_clear_6503.jpg").convert("RGB")
r = im.crop((335, 142, 405, 263)).resize((210, 363), Image.LANCZOS)
cut(r).save(A / "raider.png")
# talk stand-in: Isolde tile 1 of the pick sheet, knee-up, upscaled (the real talk puppet comes in L3)
p = Image.open(PF / "pick_knight_commander.jpg").convert("RGB").crop((60, 10, 320, 330))
p = p.resize((p.width * 3, p.height * 3), Image.LANCZOS).filter(ImageFilter.UnsharpMask(2, 60, 2))
cut(p).save(A / "talk_isolde.png")
print("done")
