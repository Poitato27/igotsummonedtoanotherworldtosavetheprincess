"""The castle kit: every piece, its size on the grid and its sockets.

Plain Python (no Blender), so the layout check runs anywhere, also in CI.

The grid
--------
One cell is CELL metres square. x grows to the east (right on the plan), y grows to the north (up on the plan,
away from the day screen camera). A piece fills a block of cells (w x d) and can turn in steps of 90 degrees.

Every piece is drawn "facing south": its front (door side) points to -y, toward the camera. turn 1 turns it
90 degrees to the left (front faces east), turn 2 faces north, turn 3 faces west.

Sockets
-------
A socket sits on one cell of the piece and points out of one side of it. The check (check.py) looks at the cell
in front of the socket:

  door   needs a road cell there (a door that opens onto grass or a wall is an error).
  wall   needs a piece there with a wall socket pointing back (wall ends must meet).
  wall?  may join a wall (towers: a wall can come in from any side, but doesn't have to).
  gate   the outside of a gate: needs a road cell there too, so the road leaves the castle.
"""

CELL = 4.0  # metres per grid cell

N, E, S, W = (0, 1), (1, 0), (0, -1), (-1, 0)

# id: (w, d, [(x, y, dir, kind), ...], what it is)
PIECES = {
    # walls and towers
    "wall":        (1, 1, [(0, 0, W, "wall"), (0, 0, E, "wall")], "Straight wall, runs east to west"),
    "tower":       (1, 1, [(0, 0, d, "wall?") for d in (N, E, S, W)], "Round tower, walls can join on any side"),
    "gate":        (1, 1, [(0, 0, W, "wall"), (0, 0, E, "wall"), (0, 0, N, "door"), (0, 0, S, "gate")],
                    "Gatehouse in the wall; road goes through it"),
    # buildings (door on the front, south side)
    "keep":        (3, 3, [(1, 0, S, "door")], "The big keep"),
    "house":       (2, 2, [(0, 0, S, "door")], "Small house (run building)"),
    "bank":        (2, 2, [(1, 0, S, "door")], "Bank with a gold roof (run building)"),
    "hall":        (3, 2, [(1, 0, S, "door")], "Long hall, like a Knight Hall or barracks"),
    "chapel":      (2, 3, [(0, 0, S, "door")], "Chapel with a bell tower"),
    "smithy":      (2, 2, [(1, 0, S, "door")], "Blacksmith with an open work shed"),
    "plot":        (2, 2, [(0, 0, S, "door"), (1, 0, S, "door")], "Empty building plot (the front must touch a road)"),
    # ground and small things
    "road":        (1, 1, [], "Cobble road"),
    "square":      (1, 1, [], "Cobble square (counts as road)"),
    "well":        (1, 1, [], "Well (stands on the square, counts as road)"),
    "tree":        (1, 1, [], "Tree"),
}

ROADLIKE = {"road", "square", "well", "gate"}
WALLS = {"wall", "tower", "gate"}


def turn_cell(x, y, w, d, turn):
    """Where local cell (x, y) of a w x d piece lands after `turn` quarter turns to the left; returns (x, y, w, d)."""
    for _ in range(turn % 4):
        x, y, w, d = d - 1 - y, x, d, w
    return x, y, w, d


def turn_dir(dx, dy, turn):
    for _ in range(turn % 4):
        dx, dy = -dy, dx
    return dx, dy


def size(piece, turn):
    w, d = PIECES[piece][0], PIECES[piece][1]
    return (d, w) if turn % 2 else (w, d)


def cells(p):
    """Grid cells a placed piece covers. p = {"piece", "at": [x, y], "turn"}."""
    w, d = size(p["piece"], p.get("turn", 0))
    x0, y0 = p["at"]
    return [(x0 + i, y0 + j) for i in range(w) for j in range(d)]


def sockets(p):
    """World sockets of a placed piece: [(cell, dir, kind)]."""
    piece, turn = p["piece"], p.get("turn", 0)
    w, d = PIECES[piece][0], PIECES[piece][1]
    x0, y0 = p["at"]
    out = []
    for x, y, dr, kind in PIECES[piece][2]:
        tx, ty, _, _ = turn_cell(x, y, w, d, turn)
        out.append(((x0 + tx, y0 + ty), turn_dir(*dr, turn), kind))
    return out


def centre(p):
    """Centre of the piece in metres (x, y)."""
    w, d = size(p["piece"], p.get("turn", 0))
    return ((p["at"][0] + w / 2) * CELL, (p["at"][1] + d / 2) * CELL)
