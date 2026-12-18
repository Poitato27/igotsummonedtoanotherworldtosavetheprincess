"""Check a castle layout: do doors open onto roads, do walls meet, does every door reach the gate?

    python tools/castle/check.py castle/layouts/test.toml [--plan out/plan.png]

Prints one line per problem and exits with 1 if there are any. --plan draws a top-down map of the layout
(needs Pillow) with the problems circled in red. Plain Python: runs without Blender, also in CI.

Rules
  1. Pieces stay inside the layout and don't overlap.
  2. A door has a road (or square) in front of it.
  3. A wall end meets another wall, tower or gate that points back at it.
  4. A gate has road on both sides.
  5. Every door can reach a gate by walking on road.
"""
import argparse
import os
import sys
from collections import deque

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pieces import PIECES, ROADLIKE, cells, sockets  # noqa: E402
from layout import load  # noqa: E402


def check(lay):
    W, D = lay["size"]
    problems = []  # (cell, text)
    owner = {}
    for p in lay["pieces"]:
        for c in cells(p):
            if not (0 <= c[0] < W and 0 <= c[1] < D):
                problems.append((c, f"{p['id']} sticks out of the layout at {c}"))
            if c in owner:
                problems.append((c, f"{p['id']} overlaps {owner[c]['id']} at {c}"))
            else:
                owner[c] = p
    road = {c for c, p in owner.items() if p["piece"] in ROADLIKE}

    def at(c):
        return owner.get(c)

    doors = []
    for p in lay["pieces"]:
        for cell, (dx, dy), kind in sockets(p):
            front = (cell[0] + dx, cell[1] + dy)
            q = at(front)
            if kind in ("door", "gate"):
                if front not in road:
                    what = q["id"] if q else "nothing"
                    problems.append((front, f"{p['id']}: door at {cell} opens onto {what}, not a road"))
                else:
                    doors.append((p, front))
            elif kind == "wall":
                back = (-dx, -dy)
                ok = q is not None and any(c2 == front and d2 == back and k2.startswith("wall")
                                           for c2, d2, k2 in sockets(q))
                if not ok:
                    what = q["id"] if q else "an open gap"
                    problems.append((front, f"{p['id']}: wall end at {cell} meets {what}"))
    # rule 5: every door reaches a gate over road cells
    gates = [p for p in lay["pieces"] if p["piece"] == "gate"]
    seen = set()
    todo = deque(c for g in gates for c in cells(g))
    seen.update(todo)
    while todo:
        x, y = todo.popleft()
        for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if n in road and n not in seen:
                seen.add(n)
                todo.append(n)
    for p, front in doors:
        if p["piece"] != "gate" and front not in seen:
            problems.append((front, f"{p['id']}: its road doesn't lead to a gate"))
    return problems


COLOURS = {"wall": (120, 112, 100), "tower": (90, 84, 76), "gate": (150, 70, 50), "keep": (70, 80, 120),
           "house": (190, 150, 100), "bank": (215, 175, 60), "hall": (110, 120, 160), "chapel": (200, 200, 210),
           "smithy": (130, 90, 70), "plot": (160, 140, 110), "road": (200, 195, 180), "square": (215, 210, 195),
           "well": (100, 140, 190), "tree": (60, 110, 60)}


def plan(lay, problems, path, px=32):
    from PIL import Image, ImageDraw
    W, D = lay["size"]
    m = px
    img = Image.new("RGB", (W * px + 2 * m, D * px + 2 * m), (96, 130, 80))
    g = ImageDraw.Draw(img)

    def box(x, y, w=1, d=1):  # grid y grows up, image y grows down
        return (m + x * px, m + (D - y - d) * px, m + (x + w) * px - 1, m + (D - y) * px - 1)

    for i in range(W + 1):
        g.line([(m + i * px, m), (m + i * px, m + D * px)], fill=(86, 118, 72))
    for j in range(D + 1):
        g.line([(m, m + j * px), (m + W * px, m + j * px)], fill=(86, 118, 72))
    for i in range(W):
        g.text((m + i * px + px // 2 - 4, m + D * px + 6), str(i), fill=(230, 230, 220))
    for j in range(D):
        g.text((8, m + (D - 1 - j) * px + px // 2 - 6), str(j), fill=(230, 230, 220))
    for p in sorted(lay["pieces"], key=lambda p: p["piece"] not in ("road", "square")):
        cs = cells(p)
        x0, y0 = min(c[0] for c in cs), min(c[1] for c in cs)
        w = max(c[0] for c in cs) - x0 + 1
        d = max(c[1] for c in cs) - y0 + 1
        g.rectangle(box(x0, y0, w, d), fill=COLOURS[p["piece"]], outline=(30, 30, 30))
        if w * d > 1:
            g.text((box(x0, y0, w, d)[0] + 4, box(x0, y0, w, d)[1] + 3), p["id"][:10], fill=(15, 15, 15))
        for cell, (dx, dy), kind in sockets(p):
            if kind in ("door", "gate"):
                b = box(*cell)
                cx, cy = (b[0] + b[2]) / 2 + dx * px * 0.45, (b[1] + b[3]) / 2 - dy * px * 0.45
                g.rectangle((cx - 4, cy - 4, cx + 4, cy + 4), fill=(60, 30, 10))
    for c, _ in problems:
        b = box(*c)
        g.ellipse((b[0] - 4, b[1] - 4, b[2] + 4, b[3] + 4), outline=(230, 30, 30), width=3)
    img.save(path)


def main():
    a = argparse.ArgumentParser()
    a.add_argument("layout")
    a.add_argument("--plan")
    o = a.parse_args()
    lay = load(o.layout)
    problems = check(lay)
    n = len(lay["pieces"])
    if problems:
        print(f"{lay['name']}: {n} pieces, {len(problems)} problem(s):")
        for _, t in problems:
            print("  -", t)
    else:
        print(f"{lay['name']}: {n} pieces, all doors on roads, all walls closed, every door reaches a gate.")
    if o.plan:
        plan(lay, problems, o.plan)
        print("plan:", o.plan)
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main()
