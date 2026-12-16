r"""Batch 1 art jobs (unreviewed concepts). Runs gen.py once per job, in order, and logs to
E:\AI\out\princess\_batch1.log. Every image still gets its own provenance record from gen.py.

  PY staging\batch1_jobs.py [GROUP ...]     groups: style romance units backgrounds buildings (default: all)

Seeds are fixed per job so a rerun gives the same images.
"""
from __future__ import annotations

import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PY = sys.executable
LOG = Path(r"E:\AI\out\princess\_batch1.log")

# (group, recipe, name, subject, n, seed)
JOBS: list[tuple[str, str, str, str, int, int]] = []


def job(group: str, recipe: str, name: str, subject: str, n: int, seed: int) -> None:
    JOBS.append((group, recipe, name, subject, n, seed))


# ---------------------------------------------------------------- style guide samples
job("style", "concept", "style_castle_day",
    "castle courtyard by day, limestone walls, red tiled roofs, blue banners with gold crown, wooden market stalls, warm sunlight", 4, 101000)
job("style", "concept", "style_castle_night",
    "castle wall at night under full moon, torches on the battlements, round stone towers, red roofs, blue banners, cool blue moonlight and warm torch glow", 4, 102000)
job("style", "character_concept", "style_unit_lineup",
    "mature female, royal guard soldier, plate armor with blue tabard and gold crown emblem, spear, standing at attention, determined", 4, 103000)

# ---------------------------------------------------------------- romance options (GDD 7), 12 each
ROMANCE = [
    ("knight_commander", "mature female, 31 years old, knight commander, short silver hair, grey eyes, small scar on cheek, "
     "full plate armor, blue tabard with gold crown, longsword, stern expression, tall, broad shoulders"),
    ("court_mage", "mature female, 27 years old, court mage, long dark red hair in a loose braid, round glasses, green eyes, "
     "crimson and black robes with flame embroidery, holding an old tome, small flame floating above her hand, sharp smirk"),
    ("mercenary_captain", "mature female, 33 years old, mercenary captain, tanned skin, black hair in a high ponytail, "
     "amber eyes, eyepatch, worn leather armor with mismatched steel pauldrons, crossbow on her back, coin pouch on belt, gruff grin, muscular"),
    ("royal_physician", "mature female, 31 years old, royal physician, light brown hair in a neat bun, hazel eyes, calm expression, "
     "long white and blue healer coat, leather satchel of herbs and bandages, holding a staff with a blue gem, arms crossed"),
    ("flame_spellblade", "mature female, 27 years old, spellblade duelist, short spiky orange hair, gold eyes, cocky grin, "
     "red and gold half plate armor, burning sword, flowing red cape, athletic"),
    ("gate_warden", "mature female, 29 years old, gate warden, shy expression, long straight black hair with bangs, dark blue eyes, "
     "quilted blue gambeson with chainmail, guard's cloak, holding a short bow and a ring of large iron keys, slender"),
    ("wildfire_scout", "mature female, 24 years old, forest scout, wild auburn hair with leaves in it, freckles, green eyes, teasing smile, "
     "green hooded cloak, leather ranger armor, longbow with flaming arrow, quiver"),
    ("winter_duchess", "mature female, 34 years old, duchess, long platinum blonde hair in an elegant updo, ice blue eyes, cold proud expression, "
     "silver plate armor over a deep blue gown, white fur mantle, frost magic around her gauntlet, rapier, tall"),
]
for i, (name, subject) in enumerate(ROMANCE):
    job("romance", "character_concept", name, subject, 12, 200000 + i * 1000)

# ---------------------------------------------------------------- the 20 normal units: WORKING ROSTER, not in the GDD yet
# (cost, origin, classes) per unit is in staging/README.md. 6 each.
UNITS = [
    # cost 1
    ("spear_militia", "mature male, castle militia spearman, bearded, padded gambeson, kettle helmet, long spear, blue armband"),
    ("shield_maiden", "mature female, shield maiden, blonde braids, round wooden shield with blue crown, chainmail, short axe, sturdy build"),
    ("hedge_witch", "mature female, hedge witch, messy brown hair, patched dark robes with ember embroidery, gnarled staff with a burning lantern"),
    ("longbow_yeoman", "mature male, longbow yeoman, short brown beard, green tunic, leather jerkin, tall yew longbow, arrows at belt"),
    ("chapel_sister", "mature female, chapel sister, short black hair, white and red robes with a flame symbol, holding a censer and a prayer book, gentle"),
    ("cutpurse", "mature female, elf, pointed ears, rogue cutpurse, silver hair in a short ponytail, dark hooded leather outfit, twin daggers, sly smile"),
    ("elven_hunter", "mature male, elf, pointed ears, elven hunter, long green hair, leaf-pattern leather armor, recurve bow, calm"),
    # cost 2
    ("ember_acolyte", "mature male, ember acolyte, shaved head, red robes, glowing hands holding a small flame, healer of the order of the flame"),
    ("crossbow_sergeant", "mature female, crossbow sergeant, short brown hair, freckles, brigandine armor with blue tabard, heavy crossbow, confident"),
    ("pyromancer", "mature female, pyromancer, long black hair with orange tips, dark red robes, both hands wreathed in fire, intense eyes"),
    ("elven_bladedancer", "mature female, elf, pointed ears, bladedancer, long teal hair, light flowing silk and leather armor, two curved swords, graceful pose"),
    ("battle_chaplain", "mature male, battle chaplain, grey beard, plate armor under white surcoat, warhammer and holy symbol, blue cloak"),
    # cost 3
    ("shadow_duelist", "mature female, elf, pointed ears, shadow duelist, short dark purple hair, black leather coat, rapier and parrying dagger, mask over eyes"),
    ("flame_templar", "mature male, templar of the order of the flame, heavy plate armor with flame engravings, great shield, burning mace, red cape"),
    ("elven_sage", "mature female, elf, pointed ears, elven sage, long white hair, flowing green and gold robes, wooden staff with a glowing leaf crystal, serene"),
    # cost 4
    ("royal_paladin", "mature female, royal paladin, long golden hair, ornate white and gold plate armor, blue crown tabard, glowing longsword, kite shield, heroic"),
    ("elven_windrunner", "mature female, elf, pointed ears, windrunner, long braided silver green hair, light scout armor, longbow, wind swirling around her"),
    ("flame_inquisitor", "mature male, inquisitor of the order of the flame, wide brimmed hat, long red coat, fire magic in one hand, grim"),
    # cost 5
    ("ashen_champion", "mature female, ashen champion, tall muscular woman, black hair streaked with grey, blackened plate armor glowing with embers, huge greatsword"),
    ("elven_high_ranger", "mature female, elf, pointed ears, elven high ranger, regal, long silver hair with a circlet, moonlit silver armor, ornate white longbow, glowing arrow"),
]
for i, (name, subject) in enumerate(UNITS):
    job("units", "character_concept", name, subject, 6, 300000 + i * 1000)

# ---------------------------------------------------------------- backgrounds (castle day and night, board)
BG = [
    ("castle_courtyard_day", "inner castle courtyard by day, limestone walls, red tiled roofs, blue banners, well, wooden stalls, warm sunlight, blue sky"),
    ("castle_courtyard_night", "inner castle courtyard at night, full moon, limestone walls, red roofs, blue banners, torches and lit windows glowing orange"),
    ("castle_exterior_day", "medieval castle on a green hill, curtain wall, round towers with red conical roofs, gatehouse, blue banners, village below, sunny day"),
    ("castle_exterior_night", "medieval castle on a hill at night, curtain wall, round towers with red conical roofs, gatehouse, torches on walls, full moon, cool blue night"),
    ("battlefield_night", "view from the castle wall at night onto a moonlit field before the gate, torches on the battlements, enemy campfires in the distance, siege night"),
]
for i, (name, subject) in enumerate(BG):
    job("backgrounds", "background", name, subject, 4, 400000 + i * 1000)

# ---------------------------------------------------------------- building concepts (GDD 5 buildings + gate + tower), for the Blender flow
BUILD = [
    ("gatehouse", "castle gatehouse, two round towers, wooden portcullis, crenellated top, blue banners, torches, red conical roofs"),
    ("archer_tower", "round stone archer tower, red conical wooden roof, blue banner, arrow slits, castle wall"),
    ("treasury", "small stone treasury building inside a castle, heavy iron-bound door, red tiled roof, gold crown sign, guarded chests"),
    ("barracks", "stone and timber barracks building inside a castle, red tiled roof, weapon racks outside, training dummies, blue banner"),
    ("chapel", "small stone castle chapel, red tiled roof, bell tower, stained glass window, candles at the door"),
    ("market", "castle market square building, timber frame stalls with striped awnings, crates and barrels, red roofs"),
]
for i, (name, subject) in enumerate(BUILD):
    job("buildings", "concept", name, subject, 6, 500000 + i * 1000)


def main() -> None:
    groups = set(sys.argv[1:]) or {j[0] for j in JOBS}
    LOG.parent.mkdir(parents=True, exist_ok=True)
    with open(LOG, "a", encoding="utf-8") as log:
        for group, recipe, name, subject, n, seed in JOBS:
            if group not in groups:
                continue
            t0 = time.time()
            cmd = [PY, str(ROOT / "tools/art/gen.py"), recipe, name, subject, "--n", str(n), "--seed", str(seed),
                   "--note", f"batch1 {group}, unreviewed"]
            r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
            msg = f"{time.strftime('%H:%M:%S')} {group} {recipe} {name} n={n} seed={seed} rc={r.returncode} {time.time() - t0:.0f}s"
            print(msg, flush=True)
            log.write(msg + "\n")
            if r.returncode:
                log.write(r.stdout[-2000:] + r.stderr[-2000:] + "\n")
            log.flush()


if __name__ == "__main__":
    main()
