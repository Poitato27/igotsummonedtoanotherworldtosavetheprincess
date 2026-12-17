r"""Painted cut-outs for the units that still show a shield token (playable slice art queue, 17 Dec 2026).

  E:\AI\ComfyUI\.venv\Scripts\python.exe staging/units2d/units2d_jobs.py look            # look check: 4 subjects x 3 looks
  E:\AI\ComfyUI\.venv\Scripts\python.exe staging/units2d/units2d_jobs.py all --look B    # every subject in one look

Images: E:\AI\out\princess\units2d\<look>\<id>_<seed>.png (+ _cutout.png). Skips files that exist.
All characters are adults (ages from writing/roster.csv); the negative blocks nsfw and young looks.
Nothing here goes into art/ until Jorn has picked: promote by hand after review.
"""
from __future__ import annotations

import argparse
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "comfy"))
import client as C  # noqa: E402

OUT = Path(r"E:\AI\out\princess\units2d")

POS = "masterpiece, best quality, amazing quality, very aesthetic, absurdres, newest, medieval fantasy, "
NEG = ("lowres, worst quality, bad quality, bad anatomy, bad hands, extra fingers, missing fingers, extra limbs, jpeg artifacts, "
       "signature, watermark, text, logo, multiple views, nsfw, nude, cleavage, underwear, child, loli, shota, petite, young, "
       "teenage, chibi, flat chest, aged down")
NEG_EXTRA = ("sound effects, onomatopoeia, japanese text, speech bubble, blood, pedestal, magic circle, "
             "multiple weapons")
POSE = ", full body, standing, three-quarter view, facing right, light from upper left, simple background, white background"

# A = the look of the 11 paintings in art/units2d now. B and C are the "stand out" options.
LOOKS = {
    "A": ("painterly anime illustration, soft cel shading, clean lineart", ""),
    "B": ("thick outlines, bold lineart, flat color, hard cel shading, limited palette, high contrast, graphic, "
          "heraldic colors, woodcut style shadows, strong silhouette",
          "soft shading, gradient, blurry, airbrush, 3d"),
    "C": ("traditional media, gouache (medium), painterly, visible brush strokes, muted earthy palette, "
          "dramatic rim light, dark fantasy, storybook illustration",
          "shiny skin, glossy, 3d, airbrush"),
    # round 2 (Jorn leans to C, wants more options)
    "D": ("oil painting (medium), impasto, classical fantasy painting, chiaroscuro, rich deep colors, painterly, fine art",
          "flat color, cel shading, lineart, 3d"),
    "E": ("watercolor (medium), ink (medium), loose ink lines, soft color washes, paper texture, storybook illustration",
          "3d, glossy, cel shading"),
    "F": ("dark fantasy, grimdark, desaturated colors, gritty, heavy shadows, worn armor, realistic proportions, painterly, moody rim light",
          "bright colors, cute, glossy, 3d"),
    "G": ("illuminated manuscript style, flat colors, gold leaf accents, ornate borders on clothing, "
          "tapestry, heraldic, stylized",
          "3d, glossy, realistic, gradient"),
}

W = "1girl, solo, mature female, adult, "
M = "1boy, solo, mature male, adult, "
SUBJECTS = {
    # player units still on a shield token (roster.csv looks)
    "gate_spearman": W + "26 years old, gate spearman, brown hair in two thick braids, rosy cheeks, big grin, round shield, spear, blue tabard over chainmail",
    "flame_squire": M + "23 years old, squire, short red hair, light stubble, earnest face, helmet held under arm, red squire tunic over mail, scorched round shield, sword",
    "castle_archer": W + "28 years old, castle archer, short ash brown hair, hazel eyes, half smile, blue hood, longbow, quiver of grey arrows, leather bracer",
    "flame_acolyte": W + "25 years old, acolyte, long light brown hair, soft brown eyes, shy smile, simple red robe, brass lantern with a small flame, prayer beads",
    "shieldbearer": W + "35 years old, very tall, broad shoulders, muscular, short blonde hair, calm face, heavy plate armor, blue tabard, huge tower shield",
    "ember_archer": M + "30 years old, archer, black hair, wavy hair, black beard, trimmed beard, charming smile, red and black leather coat, holding a recurve bow, (bow (weapon):1.3), drawing a flaming arrow, quiver",
    "battle_priest": W + "44 years old, battle priest, grey streaked dark hair in a bun, strong arms, laughing, white and blue priest robes over chainmail, big war hammer, holy symbol necklace",
    "flame_high_priestess": W + "41 years old, high priestess, long white blonde hair, golden eyes, gentle smile, white and gold robes, tall staff topped with a sun flame",
    "elven_druid": W + "38 years old, elf, pointed ears, long brown hair with flowers and moss, green eyes, calm face, robes of leaves and bark, wooden staff with vines",
    # enemy types (Malgrave's army: red, black and iron)
    "_enemy_shieldwall": M + "enemy soldier, heavy iron armor, dark red tabard, horned closed helmet, huge rectangular tower shield, short spear, grim",
    "_enemy_raiders": M + "raider, red leather and iron armor, horned helmet, hand axe, round shield, fur cloak, snarling, running pose",
    "_enemy_engineers": M + "siege engineer, thick iron plate armor, leather apron, dark red cloth, big sledgehammer, goggles on helmet, soot, stocky",
    "_enemy_ambushers": M + "ambusher, rogue, black and dark red leather armor, hood, face mask, holding two curved daggers, lean, standing, leaning forward, ready to pounce",
    # bosses
    "brannoc_the_ram": M + "huge muscular siege knight, giant, helmet with large curled ram horns, spiral horns, heavy black and red plate armor, fur mantle, enormous war hammer with a ram head, scarred, menacing",
    "vex_the_night_hunter": W + "35 years old, night hunter, sneering, dark leather armor, dark red hooded cloak, crossbow, red eyes, black hair in a braid, tall, athletic",
    "lord_malgrave": M + "50 years old, warlord, black plate armor with red trim, horned crown helmet, long grey hair, cold stare, red cape, black greatsword",
}
LOOK_SET = ["gate_spearman", "battle_priest", "_enemy_raiders", "brannoc_the_ram"]
SEEDS = [9300, 9301]
FULL_SEEDS = [9400, 9401, 9402]


def run_one(uid: str, look: str, seed: int) -> Path:
    dst = OUT / look / f"{uid}_{seed}.png"
    if dst.exists():
        return dst
    style, extra_neg = LOOKS[look]
    g = C.load_workflow("illustrious_txt2img")
    C.remove(g, "@save_final")
    C.rewire(g, [C.node_id(g, "@lora"), 0], [C.node_id(g, "@checkpoint"), 0])
    C.rewire(g, [C.node_id(g, "@lora"), 1], [C.node_id(g, "@checkpoint"), 1])
    C.remove(g, "@lora")
    C.prune(g)
    C.set_input(g, "@positive", "text", POS + style + ", " + SUBJECTS[uid] + POSE)
    C.set_input(g, "@negative", "text", NEG + ", " + NEG_EXTRA + (", cross, crusader" if uid.startswith(("_enemy", "brannoc", "vex", "lord")) else "") + (", " + extra_neg if extra_neg else ""))
    C.set_input(g, "@size", "width", 832)
    C.set_input(g, "@size", "height", 1216)
    C.set_input(g, "@base", "seed", seed)
    C.set_input(g, "@hires", "seed", seed)
    C.set_input(g, "@hires_scale", "scale_by", 1.25)
    out = C.run(g, OUT / "_tmp")
    dst.parent.mkdir(parents=True, exist_ok=True)
    out["@save_cutout"][0].replace(dst.with_name(dst.stem + "_cutout.png"))
    out["@save"][0].replace(dst)
    return dst


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("what", choices=["look", "all"])
    ap.add_argument("--look", default="")
    ap.add_argument("--only", default="")
    ap.add_argument("--seeds", default="")
    o = ap.parse_args()
    looks = [o.look] if o.look else list(LOOKS)
    ids = o.only.split(",") if o.only else (LOOK_SET if o.what == "look" else list(SUBJECTS))
    seeds = [int(s) for s in o.seeds.split(",")] if o.seeds else (SEEDS if o.what == "look" else FULL_SEEDS)
    t0 = time.time()
    for lk in looks:
        for uid in ids:
            for s in seeds:
                p = run_one(uid, lk, s)
                print(f"{lk} {p.name} {time.time() - t0:.0f}s", flush=True)


if __name__ == "__main__":
    main()
