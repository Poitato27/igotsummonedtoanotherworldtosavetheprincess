r"""One-off: remove the painted figures and rings from the picked board picture, so test units can stand on it.

    E:\AI\ComfyUI\.venv\Scripts\python.exe staging\unit_test\clean_board.py BOARD.png OUT_DIR
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "tools", "units"))
import paint as P  # noqa: E402

TEXT = ("Remove every person, soldier, statue, figure and every coloured ring from the board, and fill those spots "
        "with the same grass and earth. Keep everything else exactly the same: the board, the thin hex lines, the "
        "middle line, the stone border, the castle wall with its empty bench slots, the four torches, the camera "
        "and the dusk light.")

src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
img = P.upload(src)
for seed in (1, 2, 3):
    got = P.run(P.graph(img, None, TEXT, seed, mp=2.0))
    dst = os.path.join(out, f"board_clean_s{seed}.png")
    open(dst, "wb").write(got["save_full"])
    print(dst, flush=True)
