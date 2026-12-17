"""After shot.js: out/*.png -> shots/<name>.jpg plus grey-scale and deutan copies, and contact sheets.
Deutan copy uses the Machado et al. 2009 deuteranopia matrix (severity 1.0) in linear RGB."""
import pathlib
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = pathlib.Path(__file__).resolve().parent
SRC, DST = HERE / "out", HERE / "shots"
DST.mkdir(exist_ok=True)
M = np.array([[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]], np.float32)
lut = ((np.arange(256) / 255.0) ** 2.2).astype(np.float32)

def deutan(im):
    a = lut[np.asarray(im.convert("RGB"))]
    b = np.clip(a @ M.T, 0, 1) ** (1 / 2.2)
    return Image.fromarray((b * 255 + .5).astype(np.uint8))

names = sorted(p.stem for p in SRC.glob("*.png"))
for n in names:
    im = Image.open(SRC / f"{n}.png").convert("RGB")
    im.save(DST / f"{n}.jpg", quality=88)
    im.convert("L").save(DST / f"{n}_grey.jpg", quality=80)
    deutan(im).save(DST / f"{n}_deutan.jpg", quality=80)

def sheet(files, path, cols=4, w=480):
    h = w * 800 // 1280
    rows = (len(files) + cols - 1) // cols
    c = Image.new("RGB", (cols * (w + 10) + 10, rows * (h + 34) + 10), (23, 20, 27))
    d = ImageDraw.Draw(c)
    try:
        f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 15)
    except OSError:
        f = None
    for i, p in enumerate(files):
        x, y = 10 + (i % cols) * (w + 10), 10 + (i // cols) * (h + 34)
        c.paste(Image.open(p).convert("RGB").resize((w, h), Image.LANCZOS), (x, y))
        d.text((x, y + h + 6), p.stem.replace("_", " "), fill=(239, 231, 212), font=f)
    c.save(path, quality=86)

sheet([DST / f"{n}.jpg" for n in names], HERE / "contact_sheet.jpg")
sheet([DST / f"{n}_grey.jpg" for n in names], HERE / "contact_sheet_grey.jpg")
sheet([DST / f"{n}_deutan.jpg" for n in names], HERE / "contact_sheet_deutan.jpg")
print(len(names), "shots")
