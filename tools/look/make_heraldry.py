"""Builds the heraldry SVGs (8 coats of arms, 8 trait charges) and a review sheet.
Run: python3 tools/look/make_heraldry.py -> art/ui/heraldry/*.svg, and review_out/heraldry/sheet.html."""
import pathlib
OUT = pathlib.Path(__file__).resolve().parents[2] / "art" / "ui" / "heraldry"   # shipped SVGs
SHEET = pathlib.Path(__file__).resolve().parents[2] / "review_out" / "heraldry"     # review sheet (not in git)
C = dict(sable="#17141B", linen="#EFE7D4", gold="#E3B53C", red="#B5262F", blue="#2C5AA8",
         green="#2D7A4C", purple="#6D3F8A", rose="#C9577A", tenne="#C4682B", navy="#1F2E5A",
         ice="#3E78A8", murrey="#7B2D4F", grey="#A9AEB6", steel="#5E6470")

# Hatching (GDD 9a, Petra Sancta lines) so no field relies on hue alone. Lines are sable at low alpha.
HATCH = {
 C["red"]: '<path d="M3 0V8" stroke="#000" stroke-opacity=".28" stroke-width="1.6"/>',
 C["murrey"]: '<path d="M3 0V8" stroke="#000" stroke-opacity=".32" stroke-width="1.6"/>',
 C["blue"]: '<path d="M0 3H8" stroke="#000" stroke-opacity=".28" stroke-width="1.6"/>',
 C["navy"]: '<path d="M0 2H8M0 5H8" stroke="#fff" stroke-opacity=".14" stroke-width="1.1"/>',
 C["ice"]: '<circle cx="2" cy="3" r=".9" fill="#000" fill-opacity=".3"/><circle cx="6" cy="3" r=".9" fill="#000" fill-opacity=".3"/>',
 C["green"]: '<path d="M-2 -2L10 10M-2 6L2 10M6 -2L10 2" stroke="#000" stroke-opacity=".28" stroke-width="1.4"/>',
 C["purple"]: '<path d="M10 -2L-2 10M2 -2L-2 2M10 6L6 10" stroke="#000" stroke-opacity=".28" stroke-width="1.4"/>',
 C["tenne"]: '<path d="M3 0V8M0 3H8" stroke="#000" stroke-opacity=".22" stroke-width="1.2"/>',
}
_PATS = {}
def F(c):
    """Fill for a tincture: hatched pattern where the GDD asks for one, else the flat color."""
    if c not in HATCH:
        return c
    pid = "h" + c[1:]
    _PATS[pid] = (f'<pattern id="{pid}" width="8" height="8" patternUnits="userSpaceOnUse">'
                  f'<rect width="8" height="8" fill="{c}"/>{HATCH[c]}</pattern>')
    return f"url(#{pid})"
SHIELD = "M2 2 H98 V56 C98 92 68 110 50 118 C32 110 2 92 2 56 Z"

# Charges on a 64x64 grid, filled with currentColor. Stroke-based ones use stroke=currentColor.
CH = {
 "tower": '<path d="M12 60V24H8V8h9v7h7V8h16v7h7V8h9v16h-4v36H38V48a6 6 0 0 0-12 0v12z"/>',
 "bow": '<g fill="none" stroke="currentColor" stroke-width="5" stroke-linecap="round"><path d="M18 6C46 18 46 46 18 58"/><path d="M18 6V58" stroke-width="2.5"/><path d="M10 32H56"/></g><path d="M56 32l-10-7v14z"/><path d="M10 32l-5-5h5zM10 32l-5 5h5z"/>',
 "star": '<path d="M32 2l7 20 21 1-16 13 6 21-18-12-18 12 6-21L4 23l21-1z"/>',
 "chalice": '<path d="M14 6h36c0 18-6 28-14 30v12h10v6H18v-6h10V36C20 34 14 24 14 6z"/><rect x="12" y="56" width="40" height="5"/>',
 "dagger": '<path d="M32 2l9 34H23z"/><rect x="14" y="36" width="36" height="7"/><rect x="28" y="43" width="8" height="12"/><circle cx="32" cy="58" r="6"/>',
 "crown": '<path d="M6 50L10 16l12 16L32 8l10 24 12-16 4 34z"/><rect x="6" y="52" width="52" height="7"/>',
 "leaf": '<path d="M54 6C20 6 8 24 10 48l-6 10 4 2 6-9c24 2 40-12 40-45z"/><path d="M14 50L44 18" stroke="#00000055" stroke-width="3"/>',
 "flame": '<path d="M32 2c4 12 18 18 18 36a18 18 0 0 1-36 0c0-10 6-14 8-22 2 6 4 8 8 10 0-10-2-16 2-24z"/>',
 "book": '<path d="M4 14c10-4 20-4 27 2v40c-7-6-17-6-27-2zM60 14c-10-4-20-4-27 2v40c7-6 17-6 27-2z"/>',
 "bird": '<path d="M8 40c10-2 18-10 24-20 4-6 10-9 16-8l8 3-6 3c0 14-10 26-26 28l-6 10-2-9-8 3z"/><circle cx="46" cy="16" r="2" fill="#00000088"/>',
 "falcon": '<path d="M4 40l20-6-6-28 18 22 10-24 2 26 14 2-4 4-12 2-8 16-4-12-16 4z"/>',
 "lily": '<path d="M32 4c6 8 6 18 0 28-6-10-6-20 0-28zM30 34C22 24 10 22 4 28c8 0 14 4 16 10zM34 34c8-10 20-12 26-6-8 0-14 4-16 10z"/><rect x="14" y="36" width="36" height="6"/><path d="M28 42h8l-2 16h-4z"/>',
 "flamesword": '<path d="M30 6h4l2 34h-8z"/><rect x="20" y="40" width="24" height="5"/><rect x="29" y="45" width="6" height="10"/><circle cx="32" cy="58" r="4"/><path d="M38 8c6 6 10 12 6 22-1-6-4-8-6-10zM26 8c-6 6-10 12-6 22 1-6 4-8 6-10z"/>',
 "portcullis": '<path d="M8 8h48v6H8zM8 24h48v4H8zM8 38h48v4H8z"/><path d="M12 8h5v52l-2.5 4-2.5-4zM24 8h5v52l-2.5 4-2.5-4zM35 8h5v52l-2.5 4-2.5-4zM47 8h5v52l-2.5 4-2.5-4z"/>',
 "snowflake": '<g stroke="currentColor" stroke-width="5" stroke-linecap="round" fill="none"><path d="M32 4V60M8 18L56 46M8 46L56 18"/><path d="M24 8l8 8 8-8M24 56l8-8 8 8M6 28l11-3-3-11M58 36l-11 3 3 11M6 36l11 3-3 11M58 28l-11-3 3-11" stroke-width="3.5"/></g>',
}

def charge(name, color, x, y, size):
    s = size / 64
    return f'<g transform="translate({x} {y}) scale({s})" color="{color}" fill="{color}">{CH[name]}</g>'

# Divisions drawn inside the shield (clipped). Each returns svg for the second tincture.
DIV = {
 "plain": lambda c: "",
 "chief": lambda c: f'<rect x="0" y="0" width="100" height="32" fill="{F(c)}"/>',
 "bend": lambda c: f'<path d="M0 0H30L100 70V120H70L0 50z" fill="{F(c)}"/>',
 "perbend": lambda c: f'<path d="M100 0V120H0z" fill="{F(c)}"/>',
 "perfess": lambda c: f'<rect x="0" y="62" width="100" height="60" fill="{F(c)}"/>',
 "wavybase": lambda c: f'<path d="M0 78q12-8 25 0t25 0 25 0 25 0V120H0z" fill="{F(c)}"/>',
 "bordure": lambda c: f'<path d="{SHIELD}" fill="none" stroke="{F(c)}" stroke-width="16"/>',
 "pale": lambda c: f'<rect x="36" y="0" width="28" height="120" fill="{F(c)}"/>',
}

def shield(field, div, div_c, ch, ch_c, cx=50, cy=50, cs=52, extra=""):
    _PATS.clear()
    body = (f'<g clip-path="url(#s)"><rect width="100" height="120" fill="{F(field)}"/>{DIV[div](div_c)}'
            f'{charge(ch, ch_c, cx - cs/2, cy - cs/2, cs)}{extra}</g>')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 120">'
            f'<defs><clipPath id="s"><path d="{SHIELD}"/></clipPath>{"".join(_PATS.values())}</defs>{body}'
            f'<path d="{SHIELD}" fill="none" stroke="{C["sable"]}" stroke-width="4"/></svg>')

# Arms. Rule of tinctures: metals gold/linen(argent) never on gold/linen; colors never on colors.
# Arms: GDD v1.9 section 9a table. No house field uses gold or the system red.
ARMS = [
 ("knight_commander", "Isolde Varn", "Blue, a linen watch-tower with a star on top, linen chief", "Her watch-tower: she holds the line.",
  shield(C["blue"], "chief", C["linen"], "tower", C["linen"], cy=72, cs=50,
         extra=charge("star", C["blue"], 40, 7, 20))),
 ("court_mage", "Maren Ashby", "Murrey, a linen open book", "Her books.",
  shield(C["murrey"], "plain", "", "book", C["linen"], cy=56, cs=60)),
 ("merc_captain", "Greta Rook", "Sable, a linen rook, a tenne border", "Her name is the bird (old canting arms).",
  shield(C["sable"], "bordure", C["tenne"], "bird", C["linen"], cy=54, cs=56)),
 ("royal_physician", "Elodie Marsh", "Linen, wavy blue base, a blue lily", "The marsh in her name; the lily of healing.",
  shield(C["linen"], "wavybase", C["blue"], "lily", C["blue"], cy=46, cs=50)),
 ("flame_spellblade", "Seraphine Vale", "Purple, a linen flaming sword, linen border", "The Order's best blade.",
  shield(C["purple"], "bordure", C["linen"], "flamesword", C["linen"], cy=56, cs=64)),
 ("gate_warden", "Wren Halloway", "Navy, a linen portcullis, a linen wren in chief", "Ten years on your gate; her name is the bird.",
  shield(C["navy"], "plain", "", "portcullis", C["linen"], cy=70, cs=46, extra=charge("bird", C["linen"], 33, 4, 34))),
 ("wildfire_scout", "Kestrel Dunmore", "Per bend green and tenne, a linen kestrel", "Her name is the bird; green woods, wildfire.",
  shield(C["green"], "perbend", C["tenne"], "falcon", C["linen"], cy=56, cs=60,
         extra=f'<path d="M100 0L0 120" stroke="{C["sable"]}" stroke-width="1"/>' )),
 ("winter_duchess", "Astrid of Eastmarch", "Linen, an ice-blue snowflake, ice-blue chief", "The frozen east road.",
  shield(C["linen"], "chief", C["ice"], "snowflake", C["ice"], cy=72, cs=48)),
]

TRAITS = [("knight", "Knight", "tower", C["blue"]), ("archer", "Archer", "bow", C["green"]),
          ("mage", "Mage", "star", C["purple"]), ("cleric", "Cleric", "chalice", C["linen"]),
          ("rogue", "Rogue", "dagger", C["steel"]), ("royal_guard", "Royal Guard", "crown", C["blue"]),
          ("elven", "Elven", "leaf", C["green"]), ("flame", "Order of the Flame", "flame", C["tenne"])]
ORIGINS = {"royal_guard", "elven", "flame"}  # origins: white field, colored charge. Classes: colored field, white charge.

def trait_svg(ch, field, n=1, origin=False):
    """Trait badge: small shield with 1-3 charges (tier shown by count).
    Classes: field in the trait color, white charge. Origins: white field, charge in the trait color."""
    fg = C["sable"] if field in (C["gold"], C["linen"]) else C["linen"]  # Cleric: linen shield, sable chalice
    if origin:
        field, fg = C["linen"], field
    pos = {1: [(50, 52, 56)], 2: [(30, 44, 36), (70, 44, 36)], 3: [(30, 38, 32), (70, 38, 32), (50, 76, 32)]}[n]
    body = "".join(charge(ch, fg, x - s/2, y - s/2, s) for x, y, s in pos)
    return shield(field, "plain", "", ch, "transparent", cs=1, extra=body)

def main():
    OUT.mkdir(parents=True, exist_ok=True)
    SHEET.mkdir(parents=True, exist_ok=True)
    for key, *_rest, svg in ARMS:
        (OUT / f"arms_{key}.svg").write_text(svg)
    for key, _n, ch, col in TRAITS:
        for n in (1, 2, 3):
            (OUT / f"trait_{key}_{n}.svg").write_text(trait_svg(ch, col, n, key in ORIGINS))
        (OUT / f"charge_{key}.svg").write_text(
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" color="{C["sable"]}" fill="{C["sable"]}">{CH[ch]}</svg>')
    # pages that cannot fetch files use one inline sprite with every badge and arm
    sym = []
    for p in sorted(OUT.glob("*.svg")):
        t = p.read_text()
        vb = t.split('viewBox="')[1].split('"')[0]
        inner = t.split(">", 1)[1].rsplit("</svg>", 1)[0].replace('id="s"', f'id="s_{p.stem}"').replace("url(#s)", f"url(#s_{p.stem})")
        for pid in set(x.split('"')[0] for x in inner.split('pattern id="')[1:]):
            inner = inner.replace(f'id="{pid}"', f'id="{pid}_{p.stem}"').replace(f"url(#{pid})", f"url(#{pid}_{p.stem})")
        sym.append(f'<symbol id="{p.stem}" viewBox="{vb}">{inner}</symbol>')
    (SHEET / "sprite.svg.txt").write_text('<svg width="0" height="0" style="position:absolute"><defs>' + "".join(sym) + "</defs></svg>")
    # review sheet
    arms = "".join(f'<div class="a"><img src="svg/arms_{k}.svg"><b>{n}</b><i>{bl}</i><span>{why}</span></div>'
                   for k, n, bl, why, _ in ARMS)
    tr = "".join(f'<div class="t"><img src="svg/trait_{k}_1.svg" class="big"><img src="svg/trait_{k}_2.svg" class="big"><img src="svg/trait_{k}_3.svg" class="big">'
                 f'<img src="svg/trait_{k}_1.svg" class="s24"><b>{n}</b></div>' for k, n, _c, _col in TRAITS)
    (SHEET / "sheet.html").write_text(f'''<!DOCTYPE html><html><head><meta charset="utf-8">
<link href="https://fonts.googleapis.com/css2?family=Grenze+Gotisch:wght@800&family=Alegreya+Sans:wght@500;700;800&family=Alegreya+Sans+SC:wght@700&display=block" rel="stylesheet">
<style>*{{margin:0;padding:0;box-sizing:border-box}}body{{width:1600px;background:#efe7d4;font-family:'Alegreya Sans';color:#17141b;padding:30px}}
h1{{font:800 44px 'Grenze Gotisch'}}h2{{font:700 18px 'Alegreya Sans SC';margin:22px 0 10px;color:#6e5a2a}}
.row{{display:flex;gap:18px;flex-wrap:wrap}}.a{{width:176px;display:flex;flex-direction:column;align-items:center;text-align:center}}.a img{{width:150px;filter:drop-shadow(4px 5px 0 #0004)}}
.a b{{font:800 19px 'Alegreya Sans';margin-top:6px}}.a i{{font:italic 500 14px 'Alegreya Sans';color:#555}}.a span{{font:500 13px 'Alegreya Sans';color:#6e5a2a}}
.t{{width:360px;display:flex;align-items:center;gap:8px;background:#17141b;padding:10px;color:#efe7d4}}.t .big{{width:58px}}.t .s24{{width:24px;margin-left:10px}}.t b{{font:700 15px 'Alegreya Sans'}}
.grey{{filter:grayscale(1)}}</style></head><body>
<h1>House arms and trait charges</h1>
<h2>The 8 romance options (old "canting arms": the charge puns on the name where it can)</h2><div class="row">{arms}</div>
<h2>Trait badges: tier 1, 2, 3 by number of charges, then the same badge at real 24 px. Classes = colored shield, origins = white shield</h2><div class="row">{tr}</div>
<h2>Grey-scale check (must still read)</h2><div class="row grey">{arms}</div>
</body></html>''')

if __name__ == "__main__":
    main()
