r"""Look round 2 (17 Dec 2026): Jorn picked the field fight and the painted hub panorama.

  E:\AI\ComfyUI\.venv\Scripts\python.exe staging/look/look_jobs2.py [--only GROUP[,GROUP]] [--sheets-only]

Same output rules as look_jobs.py (E:\AI\out\princess\look\<group>, sheets in staging/look/sheets).
"""
from __future__ import annotations

import argparse
import time

import look_jobs as L

PAINT = L.Z_STYLE["paint"]
FIELD = L.PLACES["field"]
HUB = L.HUBS["hub_panorama"]
CAM = L.CAM_FIGHT
ARMY = L.ARMY

HUB_TIME = {
    "morning": "on a bright morning, soft gold sunlight, long shadows",
    "noon": "at noon under a clear blue sky",
    "dusk": "at dusk, orange sky, first torches being lit",
    "night": "at night under a full moon, warm lit windows",
}
HUB_LEVEL = {
    "empty": "Most building plots are empty: bare dirt, a few crates, one small wooden shed.",
    "built": "Every building is upgraded: the treasury has a gold roof, the barracks is stone with a training yard, the chapel has a bell tower, the market has three stalls.",
}
FIELD_NIGHT = {
    "clear": "a clear night, full moon",
    "storm": "a thunderstorm, rain, lightning over the castle",
    "snow": "heavy snowfall, snow on the grass, icy blue light",
    "fog": "thick ground fog, lanterns glowing in the mist",
    "holy": "every castle window lit with candles, warm golden light",
    "bloodmoon": "a huge red moon, red tinted light, embers in the air",
}


def jobs() -> list[dict]:
    J: list[dict] = []

    def z(group: str, label: str, prompt: str, n: int, seed: int, w: int = 1344, h: int = 768) -> None:
        tail = " Any text or labels are short English words, no Chinese or Japanese text." if ("screen" in prompt or "HUD" in prompt or "card" in prompt) else " No text, no lettering."
        for i in range(n):
            J.append(dict(group=group, label=label, model="z", prompt=prompt + tail, seed=seed + i, w=w, h=h))

    # Hub: time of day x build level, same prompt that Jorn liked (seeds 4000-4002 painted)
    for t, tt in HUB_TIME.items():
        for lv, lt in HUB_LEVEL.items():
            z("r2_hub", f"{t} {lv}", f"{HUB.replace('on a bright morning', tt)} {lt} {PAINT}", 3, 4000)
    # Hub as the day screen (UI mockup)
    z("r2_hub_ui", "day screen", "A fantasy strategy game day screen at 1280x800: the painted castle courtyard hub fills the screen, small gold labels float over each building (Treasury, Barracks, Chapel, Market), a castle health bar and gold counter top left, a parchment card on the right with tonight's enemy, a Start Night button bottom right. " + HUB + " " + PAINT, 6, 4400, 1280, 800)

    # Field: Night Effects
    for k, t in FIELD_NIGHT.items():
        z("r2_field_night", k, f"{FIELD} Tonight: {t}. {CAM} {ARMY} {PAINT}", 3, 5000)
    # Field: camera height and prep vs fight
    z("r2_field_cam", "high camera", f"{FIELD} Seen from high above at a steep angle, almost top down, the hexagon grid very clear. {ARMY} {PAINT}", 3, 5200)
    z("r2_field_cam", "low camera", f"{FIELD} Seen from a low angle just behind the defenders' backs, the wall towering behind the camera, the forest ahead. {ARMY} {PAINT}", 3, 5300)
    z("r2_field_cam", "prep calm", f"{FIELD} Before the battle: the defenders stand still on glowing hexes, a row of waiting soldiers along the foot of the wall like a bench, the raiders shown as faint red ghost outlines at the forest edge. {CAM} {PAINT}", 3, 5400)
    z("r2_field_cam", "mid fight", f"{FIELD} In the middle of the battle: clashing swords, fire spells, arrows from the wall, health bars over the fighters. {CAM} {ARMY} {PAINT}", 3, 5500)
    # Big fights
    z("r2_field_boss", "Malgrave", f"{FIELD} A giant dark lord in black and red armor with a horned helm leads the raiders, twice the size of the others, red cape. {CAM} {ARMY} {PAINT}", 3, 5600)
    z("r2_field_boss", "Brannoc", f"{FIELD} Snow. A huge warrior with a ram horn helmet and a giant hammer leads the raiders. {CAM} {ARMY} {PAINT}", 3, 5700)
    z("r2_field_boss", "elite", f"{FIELD} An armored raider champion with a glowing red mark over his head leads the raiders. {CAM} {ARMY} {PAINT}", 2, 5800)
    # Clean base plates at real screen size for the HUD mock (no people, so the overlay test is honest)
    z("r2_plate", "field plate", f"{FIELD} Empty, no people. {CAM} {PAINT}", 4, 5900, 1280, 800)
    z("r2_plate", "hub plate", f"{HUB} {PAINT}", 4, 4000, 1280, 800)
    z("r2_plate2", "field plate", "A wide empty moonlit grass meadow at night, seen from a high three-quarter angle. In the background a medieval castle wall with a gatehouse and towers, a dark pine forest on both sides. The meadow in the middle is open, flat and completely empty: no people, no soldiers, no figures, no animals, only grass, a few stones and wildflowers. Torches burn on the castle wall only. " + PAINT, 6, 5950, 1280, 800)
    flip = ("Seen from high above at a steep angle, looking out from over the castle: the top of a medieval stone castle wall "
            "with battlements and two torches runs across the whole bottom edge of the image, close to the camera. Beyond it an "
            "open, flat, completely empty moonlit grass meadow fills the middle of the picture: no people, no soldiers, no figures, "
            "only short grass, a few stones and wildflowers. At the top of the picture the dark edge of a pine forest. ")
    z("r3_plate", "flip clear", flip + PAINT, 6, 6500, 1280, 800)
    z("r3_plate", "flip storm", flip + "A thunderstorm, rain, lightning over the forest. " + PAINT, 2, 6600, 1280, 800)
    z("r3_plate", "flip snow", flip + "Heavy snowfall, snow on the grass, icy blue light. " + PAINT, 2, 6700, 1280, 800)
    z("r3_plate", "flip bloodmoon", flip + "A huge red moon low over the forest, red tinted light. " + PAINT, 2, 6800, 1280, 800)
    # One world: day hub and night field are the same castle
    z("r2_world", "castle from field by day", f"The same castle seen from the grass field outside its walls on a sunny morning after a battle: broken arrows, a repaired gate, blue banners. {PAINT}", 3, 6000)
    z("r2_world", "dawn after the fight", f"Dawn breaks over the grass field outside a medieval castle after a night battle, soldiers in blue tabards walk back to the gate, mist, golden light. {PAINT}", 3, 6100)
    return J


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    ap.add_argument("--sheets-only", action="store_true")
    o = ap.parse_args()
    only = {s for s in o.only.split(",") if s}
    J = [j for j in jobs() if not only or j["group"] in only]
    groups: dict = {}
    t0 = time.time()
    for k, j in enumerate(J):
        dst = L.OUT / j["group"] / f"{j['label'].replace(' ', '_')}_{j['seed']}.png"
        groups.setdefault(j["group"], []).append((dst, j["label"]))
        if o.sheets_only or dst.exists():
            continue
        L.run_one(j, dst)
        print(f"[{k + 1}/{len(J)}] {dst.name}  {time.time() - t0:.0f}s", flush=True)
    for g, items in groups.items():
        print("sheet", L.sheet(g, items), flush=True)


if __name__ == "__main__":
    main()
