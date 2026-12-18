"""Bakes the period UI material tiles from the mock textures (screen_mocks/period/tex).
Run: python3 bake_textures.py <mock tex folder>. Every op is per pixel, so the tiles stay seamless."""
import sys
from PIL import Image, ImageChops
src = sys.argv[1]
def load(n): return Image.open(f"{src}/{n}").convert("L")
def tint(gray, color, gain, mid):
    # brightness 1.0 at the texture's mean, contrast `gain`, then times color
    lut = [max(0, min(255, int(255 * (1 + (v - mid) / 255 * gain)))) for v in range(256)]
    g = gray.point(lut)
    out = Image.merge("RGB", [g.point(lambda v, c=c: min(255, v * c // 255)) for c in color])
    return out
tiles = {
    "parch": ("mottle.png", (232, 218, 182), 1.3, 167),
    "wood": ("grain.png", (128, 86, 54), 1.6, 110),
    "metal": ("metal.png", (92, 92, 98), 1.5, 107),
    "cloth": ("weave.png", (255, 255, 255), 1.4, 137),
}
def mirror_tile(im):
    # the source tiles are not seamless; a 2x2 mirrored tile is
    w, h = im.size
    out = Image.new(im.mode, (w * 2, h * 2))
    out.paste(im, (0, 0))
    out.paste(im.transpose(Image.FLIP_LEFT_RIGHT), (w, 0))
    out.paste(im.transpose(Image.FLIP_TOP_BOTTOM), (0, h))
    out.paste(im.transpose(Image.ROTATE_180), (w, h))
    return out
for name, (f, col, gain, mid) in tiles.items():
    mirror_tile(tint(load(f), col, gain, mid)).save(f"tex/{name}.png")
