r"""Look exploration (17 Dec 2026): concept art per screen and per visual direction.

Mood pictures only, nothing here goes into the game. Directions and screens: docs/look/.

  E:\AI\ComfyUI\.venv\Scripts\python.exe staging/look/look_jobs.py [--only GROUP[,GROUP]] [--sheets-only]

Images go to E:\AI\out\princess\look\<group>\, one contact sheet per group to staging/look/sheets/<group>.jpg.
Skips images that already exist, so it can be stopped and run again.
Models: Z-Image Turbo for places and screen mockups (fast, good layout), WAI-Illustrious for characters
(Isolde with her LoRA, trigger "isldvarn"). All characters are adults; the negative prompt blocks nsfw and young looks.
"""
from __future__ import annotations

import argparse
import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "comfy"))
import client as C  # noqa: E402

OUT = Path(r"E:\AI\out\princess\look")
SHEETS = ROOT / "staging" / "look" / "sheets"
LOG = OUT / "log.jsonl"

# ------------------------------------------------------------------ styles

Z_STYLE = {
    "paint": "Painterly anime fantasy illustration, soft cel shading, rich color, warm torchlight against cool moonlight, game concept art, highly detailed.",
    "toon3d": "Stylized 3D game render, hand-painted textures, chunky readable shapes, soft global illumination, polished high-budget strategy game look.",
    "hd2d": "HD-2D look: crisp 2D anime sprite characters standing on a detailed 3D miniature diorama, tilt-shift depth of field, bloom, glowing lanterns.",
    "ink": "Storybook look: ink lines and watercolor washes on parchment, muted earthy palette with gold leaf accents, hand-drawn medieval manuscript feel.",
}
CAM_FIGHT = ("Seen from a high three-quarter angle behind the defenders, like an autobattler strategy game. "
             "A clear hexagonal battle grid, about 7 hexes wide, the defenders on the near half, the attackers on the far half.")
ARMY = ("Defenders: adult women and men in crown-blue tabards and silver armor, a knight, archers, a fire mage, a healer. "
        "Attackers: red-armored raiders with horned helmets.")

IL_POS = "masterpiece, best quality, amazing quality, very aesthetic, absurdres, newest, medieval fantasy, painterly anime illustration, "
IL_NEG = ("lowres, worst quality, bad quality, bad anatomy, bad hands, extra fingers, jpeg artifacts, signature, watermark, text, "
          "nsfw, nude, cleavage, underwear, child, loli, shota, petite, young, teenage, chibi, flat chest")

PLACES = {
    "war_table": "A huge carved oak war table in a candlelit stone war room of a medieval castle at night. The tabletop is a hand-painted battle map. Small painted miniature figures stand on it and come alive with magic: tiny spell sparks, tiny arrows in flight. Candles, rolled maps, a goblet and gold coins on the table edge.",
    "courtyard": "The inner courtyard of a medieval stone castle at night. The flagstone floor is laid in large hexagon tiles. The keep rises behind the defenders; red-armored raiders pour in through the broken main gate on the far side. Torches on the walls, banners, moonlight, flying sparks.",
    "field": "A moonlit grass field just outside a medieval castle. The castle wall and gatehouse rise right behind the defenders, archers on the battlements. A faint glowing hexagon grid on the grass. On the far side the dark forest edge, raiders stepping out with torches.",
}
WEATHER = {
    "storm": "a thunderstorm, rain, lightning over the castle",
    "snow": "heavy snowfall, snow on the stones, icy blue light",
    "fog": "thick ground fog, lanterns glowing in the mist",
    "holy": "every window lit with candles, warm golden holy light, chapel bells",
    "bloodmoon": "a huge red moon, red tinted light, embers in the air",
}
HUBS = {
    "castle_island": "An isometric view of a whole small medieval castle on a grassy hill, sunny morning. Inside the walls: a treasury with a gold dome, a barracks with a training yard, a small chapel, a market square, scaffolding on an empty building plot. Tiny people at work. Clean readable shapes, like a city builder game.",
    "hub_panorama": "A wide side-on painted panorama of a medieval castle courtyard on a bright morning, like the hub town of a 2D game. A row of places to visit: a treasury door with coins, barracks with weapon racks, a chapel with a stained glass window, a market stall, the keep gate. Banners, flowers, washing lines.",
    "war_room_day": "A sunlit war room in a castle keep in the morning. A big oak table with a painted map and a carved wooden model of the castle on it, ledgers, gold coins, a quill. Tall arched windows, blue banners, a fireplace, armor on a stand. Cozy and lived in.",
    "courtyard_day": "The inner courtyard of a medieval stone castle on a bright morning after a battle: soldiers repairing a broken gate, a market stall, a training dummy, a chapel door, a treasury, blue banners, the same hexagon flagstones as a battlefield. High angle view.",
}

ROMANCE = {
    "isolde": "isldvarn, knight commander, silver plate armor, blue tabard, longsword, stern expression",
    "maren": "court mage, mature female, crimson robes with gold trim, open spellbook, small flame in hand, auburn hair, sharp smile, reading glasses",
    "greta": "mercenary captain, mature female, brown leather and steel armor, crossbow, scar on cheek, short dark hair, smirk, broad shoulders",
    "elodie": "royal physician, mature female, white and blue long coat, leather satchel, glowing healing hand, blonde hair in a bun, calm smile",
    "sera": "flame spellblade, mature female, red and gold armor, flaming longsword, red hair in high ponytail, confident grin",
    "wren": "gate warden, mature female, dark blue hooded cloak, longbow, lantern, black hair, shy gentle look",
    "kes": "wildfire scout, adult woman, green hood, orange scarf, flaming arrow, tall, freckles, playful grin, woods ranger",
    "astrid": "winter duchess, mature female, silver and ice blue armored gown, white fur mantle, frost magic, platinum hair, cool proud expression",
}
IL_W = "1girl, solo, mature female, adult, "
LORA = "isolde_isldvarn.safetensors"


def jobs() -> list[dict]:
    J: list[dict] = []

    def z(group: str, label: str, prompt: str, n: int, seed: int, w: int = 1344, h: int = 768) -> None:
        for i in range(n):
            tail = " Any text or labels are short English words, no Chinese or Japanese text." if ("screen" in prompt or "HUD" in prompt or "card" in prompt) else " No text, no lettering."
            J.append(dict(group=group, label=label, model="z", prompt=prompt + tail, seed=seed + i, w=w, h=h))

    def il(group: str, label: str, tags: str, n: int, seed: int, w: int = 1216, h: int = 832, lora: bool = False) -> None:
        for i in range(n):
            J.append(dict(group=group, label=label, model="il", prompt=IL_POS + tags, seed=seed + i, w=w, h=h, lora=lora))

    # 1. Where the fight lives: 3 places x 4 looks
    for p, txt in PLACES.items():
        for s, st in Z_STYLE.items():
            z(f"fight_{p}", f"{p} {s}", f"{txt} {CAM_FIGHT} {ARMY} {st}", 4, 1000)
    # 2. Night Effects on the two outdoor places
    for p in ("courtyard", "field"):
        for wk, wt in WEATHER.items():
            z("fight_weather", f"{p} {wk}", f"{PLACES[p]} Tonight: {wt}. {CAM_FIGHT} {ARMY} {Z_STYLE['paint']}", 2, 2000)
    # 3. In-game screenshot mockups with HUD
    hud = ("A video game screenshot with a clean fantasy HUD: a castle health bar top left, trait list on the left side, "
           "a shop bar of five unit cards with anime character art at the bottom, gold coins counter. ")
    for p in PLACES:
        z("fight_hud", f"{p} hud", hud + PLACES[p] + " " + CAM_FIGHT + " " + Z_STYLE["paint"], 4, 3000)
    il("fight_il", "courtyard il", "castle courtyard, night, battle, hexagon tiles, knights, archers, female mage casting fire, armored raiders, gate, torches, moonlight, from above, wide shot, scenery, multiple others", 4, 3500)
    il("fight_il", "field il", "castle wall behind, grass field, night, battle, knights in blue tabards, archers on battlements, raiders from forest, torches, moonlight, from above, wide shot, scenery", 4, 3600)
    il("fight_il", "war table il", "war table, miniature figures, battle map, candlelight, castle interior, night, magic sparks, from above, still life, scenery, no humans", 4, 3700)

    # 4. Day / castle hub: 4 hubs x 2 looks + Illustrious
    for h, txt in HUBS.items():
        for s in ("paint", "toon3d"):
            z(f"day_{h}", f"{h} {s}", f"{txt} {Z_STYLE[s]}", 3, 4000)
        z(f"day_{h}", f"{h} ink", f"{txt} {Z_STYLE['ink']}", 2, 4100)
    il("day_il", "war room + Isolde", IL_W + ROMANCE["isolde"] + ", war room, leaning over map table, morning sunlight, arched windows, banners, castle interior, wide shot", 4, 4500, lora=True)
    il("day_il", "courtyard day", "castle courtyard, morning, market stall, soldiers repairing gate, chapel, banners, flowers, from above, scenery, multiple others", 4, 4600)

    # 5. Screens
    z("scr_title", "title", "A fantasy game title screen: a medieval castle on a cliff at night under a big moon, torches on the walls, a red enemy army camp fires in the valley. A female knight in silver armor and a blue cape stands on the wall looking out. Space at the left for a menu. " + Z_STYLE["paint"], 4, 5000)
    il("scr_title", "title il", IL_W + ROMANCE["isolde"] + ", standing on castle wall, night, full moon, cape, wind, looking at viewer, enemy campfires in valley, from below, wide shot", 4, 5100, lora=True)
    z("scr_partner", "partner pick", "A fantasy game character select screen: five adult heroines in a row on a stone balcony at dusk, each lit by her own color (silver knight, crimson mage, steel mercenary, white healer, red flame swordswoman). A gold framed name plate under the middle one. " + Z_STYLE["paint"], 4, 5200)
    z("scr_bond", "bond chat", "A visual novel dialogue screen from a fantasy game: a large waist-up portrait of an adult female knight in silver armor on the right, a dark dialogue box with gold edges at the bottom, two reply buttons, the background a castle gate at night with a lantern. " + Z_STYLE["paint"], 4, 5300)
    il("scr_bond", "chat portrait il", IL_W + ROMANCE["isolde"] + ", cowboy shot, castle gate, night, lantern light, soft smile, looking at viewer, leaning on wooden bar", 4, 5400, w=832, h=1216, lora=True)
    z("scr_gallery", "gallery", "A fantasy game gallery screen: a wall of gold-framed character portraits in a candlelit castle hall, some framed pictures covered by velvet curtains with a lock and heart icons, one selected and glowing. " + Z_STYLE["paint"], 4, 5500)
    z("scr_runend", "run end", "A fantasy game victory screen at dawn: the battered castle in golden sunrise light, blue banners still flying, the army cheering on the walls, a gold framed result panel with a progress bar and heart icons. " + Z_STYLE["paint"], 4, 5600)
    z("scr_shop", "shop cards", "A close-up of a fantasy autobattler shop bar: five tall unit cards side by side, each with anime character art of an adult soldier (knight, archer, mage, healer, mercenary), a gold coin cost, trait icons, colored frames by rarity (grey, green, blue, purple, gold). Dark wood and gold UI. " + Z_STYLE["paint"], 4, 5700)
    z("scr_relic", "relic pick", "A fantasy game reward screen: choose one of three relic cards laid on a dark velvet war table: a battle standard, a whetstone set, a glowing mana crystal. Gold frames, candlelight. " + Z_STYLE["paint"], 4, 5800)
    z("scr_dayshop", "day shop", "A fantasy strategy game management screen: a parchment ledger on the left listing castle upgrades with gold costs (Treasury, Barracks, Chapel, Market), the castle in morning light on the right, a wax-sealed card pinned top right showing tonight's enemy. " + Z_STYLE["paint"], 4, 5900)
    z("scr_unlocks", "unlocks", "A fantasy game unlock screen: a big illustrated map of the kingdom on a wall, wax seals and pinned cards for new units, relics and buildings, some locked with chains, a gold points counter. " + Z_STYLE["paint"], 4, 6000)
    z("scr_dawn", "dawn card", "A fantasy game dawn screen: a castle wall at sunrise, a tall parchment card in the middle with a moon icon, tonight's weather and enemy banner, a heart icon at the bottom. " + Z_STYLE["paint"], 3, 6100)
    il("scr_boss", "Lord Malgrave", "1boy, solo, mature male, adult, dark lord, black and red armor, horned helm under arm, long grey hair, cruel smile, red cape, burning village behind, night, upper body, dramatic lighting", 4, 6200)
    il("scr_boss", "Brannoc the Ram", "1boy, solo, mature male, huge warrior, ram horn helmet, fur armor, giant war hammer, scarred, snow, night, full body, dramatic lighting", 2, 6300)
    il("scr_boss", "Vex the Night Hunter", "1girl, solo, mature female, adult, night hunter, dark leather armor, crossbow, hooded, moonlight, forest, full body, red eyes", 2, 6400)

    # 6. The romance options in the look (Isolde with LoRA)
    for k, tags in ROMANCE.items():
        il("chars", k, IL_W + tags + ", full body, standing, castle courtyard, night, torchlight", 3, 7000, w=832, h=1216, lora=(k == "isolde"))
    z("chars_scale", "board figures", "A row of eight small stylized 3D game figurines of adult heroines on round bases, each in her own color: silver knight, crimson mage, mercenary with crossbow, white healer, red flame swordswoman, dark blue archer with lantern, green scout, ice duchess. Adult proportions, readable silhouettes, soft studio light. " + Z_STYLE["toon3d"], 4, 7500)
    return J


def run_one(j: dict, dst: Path) -> None:
    if j["model"] == "z":
        g = C.load_workflow("zimage_turbo")
        C.set_input(g, "@positive", "text", j["prompt"])
        C.set_input(g, "@size", "width", j["w"]); C.set_input(g, "@size", "height", j["h"])
        C.set_input(g, "@base", "seed", j["seed"])
    else:
        g = C.load_workflow("illustrious_txt2img")
        for t in ("@save_cutout", "@save_final"):
            C.remove(g, t)
        if j.get("lora"):
            C.set_input(g, "@lora", "lora_name", LORA)
        else:
            C.rewire(g, [C.node_id(g, "@lora"), 0], [C.node_id(g, "@checkpoint"), 0])
            C.rewire(g, [C.node_id(g, "@lora"), 1], [C.node_id(g, "@checkpoint"), 1])
            C.remove(g, "@lora")
        C.prune(g)
        C.set_input(g, "@positive", "text", j["prompt"])
        C.set_input(g, "@negative", "text", IL_NEG)
        C.set_input(g, "@size", "width", j["w"]); C.set_input(g, "@size", "height", j["h"])
        C.set_input(g, "@base", "seed", j["seed"]); C.set_input(g, "@hires", "seed", j["seed"])
        C.set_input(g, "@hires_scale", "scale_by", 1.25)
    C.set_input(g, "@save", "filename_prefix", "look/tmp")
    saved = C.run(g, OUT / "_tmp")
    src = saved["@save"][0]
    dst.parent.mkdir(parents=True, exist_ok=True)
    src.replace(dst)
    with LOG.open("a", encoding="utf-8") as f:
        f.write(json.dumps({**j, "file": str(dst), "graph": C.graph_hash(g)}) + "\n")


def sheet(group: str, items: list[tuple[Path, str]]) -> Path:
    from PIL import Image, ImageDraw, ImageFont
    ims = [(Image.open(p).convert("RGB"), lab) for p, lab in items if p.exists()]
    portrait = ims[0][0].height > ims[0][0].width
    tw, th = (300, 438) if portrait else (480, 274)
    cols = 6 if portrait else 4
    rows = -(-len(ims) // cols)
    pad, cap = 6, 22
    W = cols * (tw + pad) + pad
    H = rows * (th + cap + pad) + pad + 40
    sh = Image.new("RGB", (W, H), (24, 22, 20))
    d = ImageDraw.Draw(sh)
    try:
        f = ImageFont.truetype("arial.ttf", 15); fb = ImageFont.truetype("arialbd.ttf", 22)
    except OSError:
        f = fb = ImageFont.load_default()
    d.text((pad + 4, 8), group, fill=(230, 200, 120), font=fb)
    for i, (im, lab) in enumerate(ims):
        x = pad + (i % cols) * (tw + pad)
        y = 40 + pad + (i // cols) * (th + cap + pad)
        im.thumbnail((tw, th))
        sh.paste(im, (x + (tw - im.width) // 2, y))
        d.text((x + 2, y + th + 3), f"{i + 1}. {lab}", fill=(220, 220, 220), font=f)
    SHEETS.mkdir(parents=True, exist_ok=True)
    out = SHEETS / f"{group}.jpg"
    sh.save(out, quality=88)
    return out


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    ap.add_argument("--sheets-only", action="store_true")
    o = ap.parse_args()
    only = {s for s in o.only.split(",") if s}
    J = [j for j in jobs() if not only or j["group"] in only]
    groups: dict[str, list[tuple[Path, str]]] = {}
    t0 = time.time()
    for k, j in enumerate(J):
        dst = OUT / j["group"] / f"{j['label'].replace(' ', '_').replace('+', '')}_{j['seed']}.png"
        groups.setdefault(j["group"], []).append((dst, j["label"]))
        if o.sheets_only or dst.exists():
            continue
        run_one(j, dst)
        print(f"[{k + 1}/{len(J)}] {dst.name}  {time.time() - t0:.0f}s", flush=True)
    for g, items in groups.items():
        print("sheet", sheet(g, items), flush=True)


if __name__ == "__main__":
    main()
