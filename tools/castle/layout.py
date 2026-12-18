"""Read a castle layout file (TOML) into a flat list of placed pieces.

A layout file:

    name = "test"
    size = [16, 14]            # grid cells, x by y

    [[piece]]                  # one piece
    id = "keep"                # optional name; the Blender object gets this name
    piece = "keep"             # kind, see tools/castle/pieces.py
    at = [6, 10]               # the piece's lower-left cell (after turning)
    turn = 0                   # 0..3 quarter turns to the left (0 = front faces the camera)

    [[run]]                    # a straight line of 1-cell pieces, one piece per cell
    piece = "wall"
    from = [1, 0]
    to = [14, 0]               # walls on a north-south run turn by themselves
    skip = [[7, 0]]            # cells left out (put a gate or tower there)

Each run cell becomes its own piece (wall_x1_y0, ...), so any wall can be moved or swapped later.
"""
import tomllib

from pieces import PIECES


def load(path):
    with open(path, "rb") as f:
        data = tomllib.load(f)
    placed = []
    for i, p in enumerate(data.get("piece", [])):
        if p["piece"] not in PIECES:
            raise SystemExit(f"{path}: unknown piece '{p['piece']}' (piece {i + 1})")
        placed.append({"id": p.get("id") or f"{p['piece']}_x{p['at'][0]}_y{p['at'][1]}", "piece": p["piece"],
                       "at": list(p["at"]), "turn": int(p.get("turn", 0)) % 4,
                       "state": p.get("state", "built")})
    for r in data.get("run", []):
        (x0, y0), (x1, y1) = r["from"], r["to"]
        if x0 != x1 and y0 != y1:
            raise SystemExit(f"{path}: a run must be a straight line, got {r['from']} to {r['to']}")
        skip = {tuple(c) for c in r.get("skip", [])}
        dx = (x1 > x0) - (x1 < x0)
        dy = (y1 > y0) - (y1 < y0)
        turn = r.get("turn", 1 if dx == 0 else 0)
        n = max(abs(x1 - x0), abs(y1 - y0)) + 1
        for k in range(n):
            c = (x0 + dx * k, y0 + dy * k)
            if c in skip:
                continue
            placed.append({"id": f"{r['piece']}_x{c[0]}_y{c[1]}", "piece": r["piece"], "at": list(c),
                           "turn": turn % 4, "state": "built"})
    ids = [p["id"] for p in placed]
    dup = {i for i in ids if ids.count(i) > 1}
    if dup:
        raise SystemExit(f"{path}: two pieces share a name: {', '.join(sorted(dup))}")
    return {"name": data.get("name", "castle"), "size": data.get("size", [16, 16]),
            "camera": data.get("camera", {}), "pieces": placed}
