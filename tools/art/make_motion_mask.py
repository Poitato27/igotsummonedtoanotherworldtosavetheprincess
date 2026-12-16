r"""Starts the motion mask for an alive background (ambience.md): finds the lit torches, braziers and windows in
the NIGHT variant and paints them into the green (flicker) channel. Sway (red) and shimmer (blue) are painted
by hand on top, in Krita or any editor with channels, because only a person knows what should move.

  <comfy python> tools/art/make_motion_mask.py NIGHT.png OUT_mask.png [--threshold 0.72] [--grow 6]

A pixel is a light when it is bright and warm (high value, red > blue) in the night picture. The mask is grown
and blurred so the flicker fades out round each light. Check the result over the picture before using it.
"""
from __future__ import annotations

import argparse


def main() -> None:
    import numpy as np
    from PIL import Image, ImageFilter
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("night")
    ap.add_argument("out")
    ap.add_argument("--threshold", type=float, default=0.72, help="brightness (0-1) above which a warm pixel is a light")
    ap.add_argument("--grow", type=int, default=6, help="pixels to grow each light by")
    o = ap.parse_args()
    im = Image.open(o.night).convert("RGB")
    a = np.asarray(im, dtype=np.uint8)
    r, g, b = (a[..., i].astype(np.int16) for i in range(3))
    value = a.max(axis=2)
    warm = (r - b > 40) & (r >= g)
    light = ((value >= int(o.threshold * 255)) & warm).astype(np.uint8) * 255
    m = Image.fromarray(light, "L")
    if o.grow > 0:
        m = m.filter(ImageFilter.MaxFilter(o.grow * 2 + 1))
        m = m.filter(ImageFilter.GaussianBlur(o.grow))
    zero = Image.new("L", im.size, 0)
    Image.merge("RGBA", (zero, m, zero, Image.new("L", im.size, 255))).save(o.out)
    share = float((np.asarray(m) > 32).mean()) * 100
    print(f"{o.out}: flicker on {share:.1f}% of the picture (aim for under 5%; raise --threshold if more)")


if __name__ == "__main__":
    main()
