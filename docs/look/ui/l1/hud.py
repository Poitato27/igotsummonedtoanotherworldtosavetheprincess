"""Shared HUD parts for the L1 Heraldry mocks (GDD v1.9). Each function returns an HTML string.
Pages are built by build.py; positions follow the GDD 'Prep screen layout' table (1280x800)."""
import pathlib

HERE = pathlib.Path(__file__).resolve().parent
SPRITE = (HERE.parent.parent / "heraldry" / "sprite.svg.txt").read_text()
FONTS = ('<link href="https://fonts.googleapis.com/css2?family=Grenze+Gotisch:wght@600;800'
         '&family=Alegreya+Sans:ital,wght@0,500;0,700;0,800;1,500&family=Alegreya+Sans+SC:wght@700;800&display=block" rel="stylesheet">')

ICONS = '''<svg width="0" height="0" style="position:absolute"><defs>
<symbol id="i_castle" viewBox="0 0 32 32"><path d="M3 30V12h4V7h4v4h3V4h4v7h3V7h4v5h4v18h-9v-6a3 3 0 0 0-6 0v6z" fill="currentColor"/></symbol>
<symbol id="i_key" viewBox="0 0 32 32"><circle cx="10" cy="16" r="7" fill="none" stroke="currentColor" stroke-width="4"/><path d="M16 14h14v4h-3v5h-4v-5h-3v4h-4z" fill="currentColor"/></symbol>
<symbol id="i_axe" viewBox="0 0 32 32"><path d="M15 3h3v27h-3z" fill="currentColor"/><path d="M18 5c7 0 11 4 11 10-4-2-7-2-11 0z" fill="currentColor"/></symbol>
<symbol id="i_hammer" viewBox="0 0 32 32"><path d="M14 12h4v18h-4z" fill="currentColor"/><path d="M5 4h22v9H5z" fill="currentColor"/></symbol>
<symbol id="i_hare" viewBox="0 0 32 32"><path d="M3 24c3-6 9-9 15-8l3-10 2 1-1 9 3-7 2 1-3 9c3 2 4 5 3 8l-4 1-2-3h-6l-3 3H4z" fill="currentColor"/></symbol>
<symbol id="i_tshield" viewBox="0 0 32 32"><path d="M6 3h20v17c0 5-5 8-10 10-5-2-10-5-10-10z" fill="currentColor"/></symbol>
<symbol id="i_helm" viewBox="0 0 32 32"><path d="M3 6c3 2 5 5 6 8 2-3 4-4 7-4s5 1 7 4c1-3 3-6 6-8-1 5-2 8-5 11v9H8v-9C5 14 4 11 3 6z" fill="currentColor"/><path d="M11 20h10v2H11z" fill="#000"/></symbol>
<symbol id="i_up" viewBox="0 0 32 32"><path d="M16 4l13 22H3z" fill="currentColor"/></symbol>
<symbol id="i_seal" viewBox="0 0 32 32"><circle cx="16" cy="16" r="13" fill="currentColor"/></symbol>
<symbol id="i_steward" viewBox="0 0 32 32"><path d="M15 2h2v6h-2zM8 10h16v4H8zM10 14h12l-2 16h-8z" fill="currentColor"/><circle cx="16" cy="9" r="3" fill="currentColor"/></symbol>
<symbol id="i_lock" viewBox="0 0 32 32"><path d="M9 14v-4a7 7 0 0 1 14 0v4h3v16H6V14zm4 0h6v-4a3 3 0 0 0-6 0z" fill="currentColor"/></symbol>
<symbol id="i_tower" viewBox="0 0 32 32"><path d="M8 30V10H6V3h4v3h3V3h6v3h3V3h4v7h-2v20h-6v-6a2 2 0 0 0-4 0v6z" fill="currentColor"/></symbol>
<symbol id="i_bell" viewBox="0 0 32 32"><path d="M16 3c6 0 9 5 9 12v6l3 4H4l3-4v-6C7 8 10 3 16 3z" fill="currentColor"/><circle cx="16" cy="28" r="3" fill="currentColor"/></symbol>
<symbol id="i_crystal" viewBox="0 0 32 32"><path d="M16 2l8 9-8 19-8-19z" fill="currentColor"/></symbol>
<symbol id="i_standard" viewBox="0 0 32 32"><path d="M6 2h3v28H6z" fill="currentColor"/><path d="M9 4h18l-5 6 5 6H9z" fill="currentColor"/></symbol>
</defs></svg>'''


def page(css, body, title="mock"):
    return (f'<!DOCTYPE html><html><head><meta charset="utf-8"><title>{title}</title>{FONTS}'
            f'<link rel="stylesheet" href="base.css"><style>{css}</style></head><body>{SPRITE}{ICONS}{body}</body></html>')


def coin(n, cls=""):
    return f'<span class="{cls}" style="white-space:nowrap"><i class="coin"></i>{n}</span>'


def use(sym, w=24, h=None, color=None, extra=""):
    h = h or round(w * 1.2) if sym.startswith(("trait", "arms")) else (h or w)
    c = f' style="color:{color}"' if color else ""
    return f'<svg width="{w}" height="{h}"{c} {extra}><use href="#{sym}"/></svg>'


def gl(k, lin=False):
    wide = " wide" if len(k) > 1 else ""
    return f'<span class="gl{" lin" if lin else ""}{wide}">{k}</span>'


# ---------- units ----------
# id: (short name, cost, traits (origin first), sprite or None, house arms or None)
U = {
 "isolde": ("Isolde", 3, ["royal_guard", "knight", "cleric"], "u_isolde", "arms_knight_commander"),
 "maren": ("Maren", 3, ["flame", "mage", "cleric"], "u_maren", "arms_court_mage"),
 "greta": ("Greta", 3, ["royal_guard", "archer", "knight"], "u_greta", "arms_merc_captain"),
 "elodie": ("Elodie", 2, ["royal_guard", "mage", "cleric"], "u_elodie", "arms_royal_physician"),
 "sera": ("Sera", 4, ["flame", "knight", "mage"], "u_sera", "arms_flame_spellblade"),
 "wren": ("Wren", 1, ["royal_guard", "mage", "archer"], "u_wren", "arms_gate_warden"),
 "kes": ("Kes", 2, ["flame", "archer", "mage"], "u_kes", "arms_wildfire_scout"),
 "astrid": ("Astrid", 5, ["royal_guard", "knight", "mage"], "u_astrid", "arms_winter_duchess"),
 "hilde": ("Hilde", 1, ["royal_guard", "knight"], None, None),
 "tobin": ("Tobin", 1, ["flame", "knight"], None, None),
 "nell": ("Nell", 1, ["royal_guard", "archer"], None, None),
 "ottilie": ("Ottilie", 1, ["flame", "cleric"], None, None),
 "lirael": ("Lirael", 1, ["elven", "archer"], None, None),
 "magda": ("Magda", 2, ["flame", "knight"], None, None),
 "dario": ("Dario", 2, ["flame", "archer"], None, None),
 "thalia": ("Thalia", 2, ["elven", "cleric"], None, None),
 "agnes": ("Agnes", 3, ["royal_guard", "cleric"], None, None),
 "roland": ("Roland", 4, ["royal_guard", "knight"], None, None),
 "zara": ("Zara", 4, ["flame", "mage"], None, None),
 "celeste": ("Celeste", 5, ["flame", "cleric"], None, None),
}
CARD_ART = {"isolde": "card_isolde.jpg", "maren": "card_maren.jpg", "greta": "card_greta.jpg", "elodie": "card_elodie.jpg",
            "sera": "card_sera.jpg", "wren": "card_wren.jpg", "kes": "card_kes.jpg", "astrid": "card_astrid.jpg",
            "roland": "royal_champion.jpg", "zara": "pyromancer.jpg", "lirael": "elven_ranger.jpg"}
TRAIT_NAME = {"knight": "Knight", "archer": "Archer", "mage": "Mage", "cleric": "Cleric", "royal_guard": "Guard",
              "flame": "Flame", "elven": "Elven"}
TRAIT_FULL = {"royal_guard": "Royal Guard", "flame": "Order of the Flame"}
STEPS = {"knight": [2, 4, 6], "archer": [2, 4, 6], "mage": [2, 4, 6], "cleric": [2, 3], "royal_guard": [2, 4, 6],
         "flame": [3, 5], "elven": [2]}
TRAIT_COL = {"knight": "var(--azure)", "archer": "var(--vert)", "mage": "var(--purp)", "cleric": "var(--linen)",
             "royal_guard": "var(--linen)", "flame": "var(--linen)", "elven": "var(--linen)"}
HOUSE = {"isolde": "#2c5aa8", "maren": "#7b2d4f", "greta": "#17141b", "elodie": "#efe7d4", "sera": "#6d3f8a",
         "wren": "#1f2e5a", "kes": "#2d7a4c", "astrid": "#efe7d4"}
TIER = {1: "t1", 2: "t2", 3: "t3", 4: "t4", 5: "t5"}


def cost_shield(c, need=False):
    border = "var(--gules)" if need else "var(--sable)"
    return (f'<svg class="cost" viewBox="0 0 30 36"><path d="M2 2H28V18C28 27 21 32 15 34C9 32 2 27 2 18Z" fill="#efe7d4" '
            f'stroke="{border}" stroke-width="{4 if need else 2.5}"/><text x="15" y="23" text-anchor="middle" '
            f'font-family="Alegreya Sans" font-weight="800" font-size="20" fill="#17141b">{c}</text></svg>')


# ---------- field geometry (GDD: 7 columns in x 200-1000; feet rows) ----------
ROWS = [244, 285, 326, 367, 408, 449, 490, 531]


def rowf(r):
    y = ROWS[r]
    return 0.88 + 0.12 * min(1, (y - 244) / 164)


def hx(r, c):
    f = rowf(r)
    off = 0.5 if r % 2 else 0.0
    return 600 + (c - 3 + off - 0.25) * 114 * f, ROWS[r]


def hexes(focus=None, ghost_rows=None, drop=None, tint=True):
    """Board hex outlines as one SVG. focus=(r,c) gets the stitched gold outline."""
    out = ['<svg class="hex" style="left:0;top:0" width="1280" height="800">']
    for r in range(8):
        for c in range(7):
            x, y = hx(r, c)
            f = rowf(r)
            w, h = 56 * f, 27 * f
            pts = f"{x},{y-h} {x+w},{y-h/2} {x+w},{y+h/2} {x},{y+h} {x-w},{y+h/2} {x-w},{y-h/2}"
            col = "#e8a0a0" if r < 4 else "#bcd2f0"
            out.append(f'<polygon points="{pts}" fill="{"#ffffff0a" if r>=4 else "none"}" stroke="{col}" stroke-opacity=".32" stroke-width="1.3"/>')
    if drop:
        r, c = drop
        x, y = hx(r, c); f = rowf(r); w, h = 56 * f, 27 * f
        pts = f"{x},{y-h} {x+w},{y-h/2} {x+w},{y+h/2} {x},{y+h} {x-w},{y+h/2} {x-w},{y-h/2}"
        out.append(f'<polygon points="{pts}" fill="#efe7d433"/>')
    if focus:
        r, c = focus
        x, y = hx(r, c); f = rowf(r); w, h = 56 * f, 27 * f
        pts = f"{x},{y-h} {x+w},{y-h/2} {x+w},{y+h/2} {x},{y+h} {x-w},{y+h/2} {x-w},{y-h/2}"
        out.append(f'<polygon points="{pts}" fill="none" stroke="#17141b" stroke-width="7"/>'
                   f'<polygon points="{pts}" fill="none" stroke="#e3b53c" stroke-width="3" stroke-dasharray="7 4"/>')
    out.append('</svg>')
    return "".join(out)


def plate(enemy=False, hp=1.0, mp=0.3, stars=1, arms=None, width=64, charge=None, elite=False):
    col = "var(--gules)" if enemy else "var(--azure)"
    st = "★" * stars
    a = use(arms, 14, 17) if arms else ""
    ch = use(charge, 14, 14, "#efe7d4") if charge else ""
    el = '<b style="font:800 13px Alegreya Sans;color:#efe7d4;background:var(--gules);padding:0 3px">!</b>' if elite else ""
    return (f'<div class="plate" style="top:-24px">{a}{ch}{el}<span class="stars">{st}</span><div class="bars" style="width:{width}px">'
            f'<div class="hp"><i style="width:{hp*100:.0f}%;background:{col}"></i></div>'
            f'<div class="mp"><i style="width:{mp*100:.0f}%"></i></div></div></div>')


def unit_at(uid, r, c, stars=1, hp=1.0, mp=0.3, enemy=False, ghost=False, focus=False, charge=None, elite=False,
            dx=0, extra="", h=None, flip=False, img=None):
    x, y = hx(r, c)
    x += dx
    s = 0.8 + 0.2 * min(1, (y - 244) / 164)
    if enemy:
        base = 112
        src = "raider.png"
    else:
        base = 128
        src = U[uid][3] + ".png"
    if img:
        src = img
    hh = round((h or base) * s)
    ringw = round(50 * s)
    ringc = "#e05a5a" if enemy else "#7fa6e6"
    if focus:
        ringc = "#f3d27a"
    ring = (f'<div class="ring" style="bottom:-7px;width:{ringw}px;height:{round(ringw*0.36)}px;'
            f'border:{3 if focus else 2}px solid {ringc};{"border-radius:3px;transform:translateX(-50%) rotate(0deg)" if enemy else ""}"></div>')
    if enemy:  # enemy ring is a diamond-ish shape, yours a round ring (rings differ by shape, not only hue)
        ring = (f'<svg class="ring" style="bottom:-9px" width="{ringw}" height="{round(ringw*0.4)}"><polygon points="{ringw/2},1 {ringw-1},{ringw*0.2} {ringw/2},{ringw*0.4-1} 1,{ringw*0.2}" '
                f'fill="none" stroke="{ringc}" stroke-width="2"/></svg>')
    filt = "filter:grayscale(1) brightness(1.9) contrast(.7);opacity:.55;" if ghost else ""
    tf = "transform:scaleX(-1);" if flip else ""
    p = "" if ghost else plate(enemy, hp, mp, stars, None if enemy else U[uid][4], charge=charge, elite=elite)
    gch = ""
    if ghost:
        gch = (f'<div style="position:absolute;top:-22px;left:50%;transform:translateX(-50%);width:22px;height:22px;border-radius:50%;'
               f'background:var(--sable);box-shadow:0 0 0 1.5px #efe7d4;display:flex;align-items:center;justify-content:center">{use(charge or "i_hammer", 14, 14, "#efe7d4")}</div>')
    return (f'<div class="unit" style="left:{x:.0f}px;top:{y-hh:.0f}px;height:{hh}px;z-index:{10+r}">{ring}'
            f'<img class="spr" src="../a/{src}" style="height:{hh}px;{filt}{tf}">{p}{gch}{extra}</div>')


def bench_unit(uid, slot, stars=1, temp=False):
    xs = slot_x(slot)
    hh = 77
    src = U[uid][3] + ".png"
    st = "★" * stars
    return (f'<div class="unit" style="left:{xs+42}px;top:{648-hh}px;height:{hh}px;z-index:40">'
            f'<img class="spr" src="../a/{src}" style="height:{hh}px">'
            f'<div style="position:absolute;top:-6px;left:50%;transform:translateX(-50%);font:800 11px Alegreya Sans;color:#efe7d4;'
            f'background:var(--sable);padding:0 3px;letter-spacing:-1px">{st}</div></div>')


def slot_x(slot):
    if slot == 10:
        return 128
    return 216 + (slot - 1) * 84 if slot <= 4 else 728 + (slot - 5) * 84


def bench_slots(used_temp=False, focus=None):
    out = []
    for s in range(1, 10):
        x = slot_x(s)
        f = ' style="border-color:#e3b53c;border-style:dashed;border-width:3px"' if focus == s else ""
        out.append(f'<div class="abs bslot" style="left:{x+3}px;top:600px;width:78px;height:48px"{f[0:0]}></div>')
        if focus == s:
            out.append(f'<div class="fwrap" style="left:{x+1}px;top:572px;width:82px;height:80px"></div>')
    if used_temp:
        out.append('<div class="abs" style="left:131px;top:575px;width:78px;height:73px;border:3px dashed var(--gules);background:#b5262f22"></div>'
                   '<div class="abs sc" style="left:131px;top:556px;width:78px;text-align:center;font-size:12px;color:#efe7d4;background:var(--gules)">EXTRA</div>')
    return "".join(out)


def wall(pennants=()):
    """Living wall stand-in (L2 paints the real one): gate at x 560-720, pennant strip y 548-572."""
    p = []
    left = [u for u in pennants][:4]
    right = [u for u in pennants][4:8]
    for i, a in enumerate(left):
        x = 520 - 46 * (len(left) - i)
        p.append(f'<div class="abs hard2" style="left:{x}px;top:540px;width:40px">{use(a, 40, 48)}</div>')
    for i, a in enumerate(right):
        x = 734 + 46 * i
        p.append(f'<div class="abs hard2" style="left:{x}px;top:540px;width:40px">{use(a, 40, 48)}</div>')
    gate = ('<div class="abs" style="left:560px;top:540px;width:160px;height:118px;z-index:30">'
            '<svg width="160" height="118"><defs><pattern id="pc" width="18" height="18" patternUnits="userSpaceOnUse">'
            '<rect width="18" height="18" fill="#0d0b0f"/><path d="M0 9H18M9 0V18" stroke="#4a4038" stroke-width="3"/></pattern>'
            '<pattern id="st" width="40" height="22" patternUnits="userSpaceOnUse"><rect width="40" height="22" fill="#6b5c4c"/>'
            '<path d="M0 21H40M20 0V11M0 10H40M40 11V22" stroke="#3d342b" stroke-width="2"/></pattern></defs>'
            '<rect x="0" y="0" width="160" height="118" fill="url(#st)"/><rect x="0" y="0" width="160" height="10" fill="#857360"/>'
            '<path d="M28 118V54a52 40 0 0 1 104 0V118z" fill="url(#pc)" stroke="#2a231d" stroke-width="5"/>'
            '<path d="M28 108H132" stroke="#c9b89d" stroke-width="0"/></svg></div>')
    return gate + "".join(p)


def top_band(night_label, castle, lose=None, track=("", "", "", ""), cur=0, castle_state=""):
    """Run track (left), Night ribbon (middle), castle shield (right). Plain digits only."""
    tr = []
    for i, t in enumerate(track):
        if i < cur:
            fill, txt, tc = ("#efe7d4", t or "", "#17141b") if t else ("#efe7d4", "", "#17141b")
        elif i == cur:
            fill, txt, tc = ("#17141b", str(i + 1), "#efe7d4")
        else:
            fill, txt, tc = ("#17141b88", str(i + 1), "#efe7d488")
        ring = "stroke:#e3b53c;stroke-width:0" if i != cur else ""
        tr.append(f'<div style="position:relative;width:40px;height:46px">'
                  f'<svg width="40" height="46" style="position:absolute;left:0;top:0"><path d="M2 2H38V24C38 36 28 42 20 45C12 42 2 36 2 24Z" fill="{fill}" stroke="#efe7d4" stroke-width="{2.5 if i==cur else 1.5}"/></svg>'
                  f'<span style="position:absolute;left:0;right:0;top:9px;text-align:center;font:800 {16 if len(txt)>2 else 18}px Alegreya Sans;color:{tc}">{txt}</span></div>')
    track_html = ('<div class="abs" style="left:14px;top:10px;display:flex;gap:6px;align-items:flex-start">' + "".join(tr) + '</div>')
    rib = (f'<div class="abs sab" style="left:390px;top:10px;width:500px;height:50px;display:flex;align-items:center;justify-content:center;'
           f'clip-path:polygon(0 0,100% 0,96% 50%,100% 100%,0 100%,4% 50%);font:800 24px Alegreya Sans;gap:12px">{night_label}</div>')
    lose_html = ""
    if lose is not None:
        lose_html = (f'<div class="abs sab" style="left:1062px;top:128px;width:212px;height:28px;display:flex;align-items:center;justify-content:center;'
                     f'font:700 18px Alegreya Sans;gap:6px;box-shadow:0 0 0 2px var(--gules)">If you lose: up to <b style="color:#efe7d4">−{lose}</b></div>')
    sh = (f'<div class="abs hard" style="left:1162px;top:4px;width:100px;height:120px">'
          f'<div class="shieldc" style="width:100px;height:120px;background:repeating-linear-gradient(90deg,#0000 0 6px,#00000026 6px 8px),var(--gules);'
          f'display:flex;flex-direction:column;align-items:center;padding-top:12px;color:#efe7d4">'
          f'{use("i_castle", 22, 22, "#efe7d4")}<b style="font:800 44px Alegreya Sans;line-height:1">{castle}</b>'
          f'<span class="sc" style="font-size:13px">{castle_state or "CASTLE"}</span></div></div>')
    return track_html + rib + sh + lose_html


def help_line(html, left=0, top=70, width=1150):
    w = f"width:{width}px;" if width else "right:0;"
    return f'<div class="abs help cloth" style="left:{left}px;top:{top}px;{w}box-shadow:0 2px 0 #000a">{html}</div>'


def trait_banner(t, n, active_step=None, up=False, delta=None, short=True, w=172):
    """A trait row in the column: charge badge, short name, 'n / next'. Inactive = sable with a linen outline."""
    steps = STEPS[t]
    nxt = next((s for s in steps if s > n), None)
    reached = [s for s in steps if s <= n]
    tier = len(reached)
    active = tier > 0
    name = TRAIT_NAME[t]
    badge = f"trait_{t}_{max(1, min(3, tier))}"
    count = f"{n} / {nxt}" if nxt else f"{n} · max"
    pips = "".join(f'<i style="display:inline-block;width:7px;height:7px;margin-right:2px;transform:rotate(45deg);'
                   f'background:{"#e3b53c" if s<=n else "transparent"};border:1.5px solid {"#17141b" if active else "#efe7d4"}"></i>' for s in steps)
    bg = "cloth" if active else ""
    style = "" if active else "background:var(--sable);box-shadow:inset 0 0 0 2px #efe7d4;color:#efe7d4;"
    upm = f'<span style="color:{"#17141b" if active else "#efe7d4"}">{use("i_up", 14, 14)}</span>' if up else ""
    dl = ""
    if delta:
        dl = (f'<span style="position:absolute;right:-30px;top:6px;background:{"var(--azure)" if delta>0 else "var(--gules)"};color:#efe7d4;'
              f'font:800 16px Alegreya Sans;padding:2px 5px;box-shadow:2px 2px 0 #000a">{"+1" if delta>0 else "−1"}</span>')
    return (f'<div class="{bg} pen hard2" style="position:relative;width:{w}px;height:46px;display:flex;align-items:center;gap:6px;padding:0 18px 0 6px;{style}">'
            f'{use(badge, 30, 36)}<div style="flex:1;line-height:1"><div style="font:800 18px Alegreya Sans;display:flex;align-items:center;gap:3px">{name}{upm}</div>'
            f'<div style="margin-top:3px">{pips}</div></div><b style="font:800 20px Alegreya Sans">{count}</b></div>{dl}')


def trait_column(rows, extra_lines=(), more=None, top=100):
    items = "".join(f'<div style="position:relative">{r}</div>' for r in rows)
    more_html = (f'<div class="sab" style="width:120px;height:26px;display:flex;align-items:center;gap:6px;padding:0 8px;font:700 16px Alegreya Sans;box-shadow:inset 0 0 0 1.5px #efe7d4">{gl("View",True)} +{more} more</div>' if more else "")
    lines = "".join(f'<div class="cloth hard2" style="width:172px;padding:5px 8px;font:500 16px/1.15 Alegreya Sans">{l}</div>' for l in extra_lines)
    return (f'<div class="abs" style="left:4px;top:{top}px;display:flex;flex-direction:column;gap:6px;z-index:50">'
            f'<div class="rod" style="position:relative;width:176px;margin-left:0"></div>{items}{more_html}{lines}</div>')


def shop_card(uid, x, focus=False, star2=False, can_afford=True, back=False, hangout=False, up=False, sold=False, copies=0, top=670):
    name, cost, traits, spr, arms = U[uid]
    if sold:
        return (f'<div class="card" style="left:{x}px;top:{top}px;background:#221e26;box-shadow:inset 0 0 0 2px #ffffff22;display:flex;'
                f'align-items:center;justify-content:center"><span class="sc" style="color:#efe7d488;font-size:16px">SOLD</span></div>')
    art = CARD_ART.get(uid)
    tclass = TIER[cost]
    lift = "transform:translateY(-6px);" if focus else ""
    if art:
        art_html = f'<div class="art" style="background-image:url(../a/{art});{"filter:brightness(.5);" if not can_afford else ""}"></div>'
    else:
        ch = traits[1] if len(traits) > 1 else traits[0]
        art_html = (f'<div class="art nart" style="{"filter:brightness(.5);" if not can_afford else ""}">{use("trait_"+ch+"_1", 44, 52)}'
                    f'<em>art in L4</em></div>')
    trs = "".join(use(f"trait_{t}_1", 18, 22) for t in traits)
    edge = ""
    if hangout:
        edge = (f'<div style="position:absolute;left:-3px;top:-3px;bottom:-3px;width:7px;background:{HOUSE.get(uid,"#c9577a")};'
                f'box-shadow:inset -3px 0 0 var(--rose)"></div>')
    s2 = ('<div class="pen" style="position:absolute;left:30px;top:-6px;background:var(--azure);color:#efe7d4;font:800 14px Alegreya Sans;'
          'padding:2px 14px 2px 6px;box-shadow:2px 2px 0 #000a">★★</div>') if star2 else ""
    upm = (f'<div style="position:absolute;left:30px;top:-4px;width:22px;height:22px;background:var(--sable);display:flex;align-items:center;'
           f'justify-content:center;box-shadow:0 0 0 1.5px #efe7d4">{use("i_up", 14, 14, "#efe7d4")}</div>') if up and not star2 else ""
    bk = ('<div class="cloth sc" style="position:absolute;right:-4px;top:58px;font-size:12px;padding:1px 6px;box-shadow:2px 2px 0 #000a">BACK</div>') if back else ""
    pips = []
    for g in range(3):
        for k in range(3):
            i = g * 3 + k
            pips.append(f'<i class="{"on" if i < copies else ""}"></i>')
        if g < 2:
            pips.append('<b></b>')
    nm_bg = "cloth"
    fr = '<div class="fwrap" style="left:-7px;top:-7px;right:-7px;bottom:-7px"></div>' if focus else ""
    return (f'<div class="card" style="left:{x}px;top:{top}px;{lift}">'
            f'<div class="{tclass}" style="position:absolute;inset:0"></div>{art_html}'
            f'<div class="tr">{trs}</div>{cost_shield(cost, not can_afford)}{s2}{upm}{bk}'
            f'<div class="nm {nm_bg}" style="{"background:#9b9488;" if not can_afford else ""}">{name}</div>'
            f'<div class="cp">{"".join(pips)}</div>{edge}{fr}</div>')


def purse(gold, line1, line2, left=0, top=662, preview=None):
    pv = (f'<div style="font:800 18px Alegreya Sans;color:#efe7d4;margin-top:1px">{preview}</div>') if preview else ""
    return (f'<div class="abs" style="left:{left}px;top:{top}px;width:198px;height:138px;padding:6px 12px;color:#efe7d4">'
            f'<div style="display:flex;align-items:center;gap:8px;font:800 52px/1 Alegreya Sans"><i class="coin" style="width:40px;height:40px"></i>{gold}</div>'
            f'{pv}<div style="font:700 20px/1.15 Alegreya Sans;margin-top:4px">{line1}</div><div style="font:700 20px/1.15 Alegreya Sans">{line2}</div></div>')


def pennant(html, x, y, w=156, h=40, focus=False, grey=False, dark=False):
    bg = "sab" if dark else "cloth"
    st = "filter:grayscale(1);opacity:.55;" if grey else ""
    lift = "transform:translateY(-6px);" if focus else ""
    fr = f'<div class="fwrap" style="left:{x-5}px;top:{y-11 if focus else y-5}px;width:{w+10}px;height:{h+10}px"></div>' if focus else ""
    return (f'<div class="abs {bg} pen hard2" style="left:{x}px;top:{y}px;width:{w}px;height:{h}px;display:flex;align-items:center;gap:8px;'
            f'padding:0 18px 0 8px;font:800 18px Alegreya Sans;{st}{lift}">{html}</div>{fr}')


def seal(label, x, y, d=110, glyph="Hold R2", focus=False, ring=None, tag=None):
    fr = (f'<div class="abs" style="left:{x-7}px;top:{y-7-(6 if focus else 0)}px;width:{d+14}px;height:{d+14}px;border-radius:50%;'
          f'border:3px dashed var(--or);box-shadow:0 0 0 2px var(--sable),inset 0 0 0 2px var(--sable)"></div>') if focus else ""
    rg = ""
    if ring is not None:
        rg = (f'<svg class="abs" style="left:{x-6}px;top:{y-6}px" width="{d+12}" height="{d+12}"><circle cx="{(d+12)/2}" cy="{(d+12)/2}" r="{d/2+3}" '
              f'fill="none" stroke="#efe7d4" stroke-opacity=".25" stroke-width="5"/><circle cx="{(d+12)/2}" cy="{(d+12)/2}" r="{d/2+3}" fill="none" '
              f'stroke="#efe7d4" stroke-width="5" stroke-dasharray="{ring*3.1416*(d+6):.0f} 999" transform="rotate(-90 {(d+12)/2} {(d+12)/2})"/></svg>')
    tg = (f'<div class="abs cloth" style="left:{x+d-46}px;top:{y-6}px;font:800 14px Alegreya Sans;padding:1px 6px;box-shadow:2px 2px 0 #000a">{tag}</div>') if tag else ""
    return (f'{rg}<div class="abs seal" style="left:{x}px;top:{y - (6 if focus else 0)}px;width:{d}px;height:{d}px">'
            f'<span class="gl wide lin" style="height:22px;font-size:12px;margin-bottom:4px">{glyph}</span>{label}</div>{fr}{tg}')


def field_tray_bg():
    return ('<div class="abs" style="left:0;top:658px;width:1280px;height:142px;background:linear-gradient(#17141bf2,#17141b);'
            'box-shadow:0 -3px 0 #3b2a1c,0 -5px 0 #000"></div>')


def zone_tag(label, x, y):
    return f'<div class="abs cloth penL sc hard2" style="left:{x}px;top:{y}px;padding:2px 8px 2px 18px;font-size:14px">{label}</div>'


def side_tab(y=96):
    return (f'<div class="abs sab" style="left:1256px;top:{y+120}px;width:24px;height:120px;display:flex;align-items:center;justify-content:center;'
            f'box-shadow:-2px 0 0 #efe7d4"><span class="sc" style="transform:rotate(-90deg);font-size:13px;white-space:nowrap">UNIT</span></div>')


def penf(cls, style, inner, focus=False):
    """A pennant (clipped shape) whose focus stitch sits outside the clip, so it stays visible."""
    fw = '<div class="fwrap" style="left:-6px;top:-6px;right:-6px;bottom:-6px"></div>' if focus else ""
    return (f'<div style="position:relative;{"transform:translateY(-6px);" if focus else ""}">'
            f'<div class="{cls}" style="{style}">{inner}</div>{fw}</div>')
