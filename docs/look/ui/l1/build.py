"""Builds every L1 mock page: python3 build.py && node shot.js && python3 post.py
Numbers, names and rules come from GDD v1.9 (sections 3-7, 9a). Art is stand-in (see README.md)."""
import pathlib
from hud import *

HERE = pathlib.Path(__file__).resolve().parent
PAGES = {}
CARD_X = [310, 448, 586, 724, 862]


def out(name, css, body):
    PAGES[name] = page(css, body, name)


def lvl_block(level, pips_on, odds):
    sq = "".join(f'<div style="display:flex;flex-direction:column;align-items:center;gap:1px"><i class="{TIER[i+1]}" '
                 f'style="display:block;width:18px;height:18px;box-shadow:0 0 0 1.5px #efe7d4"></i>'
                 f'<b class="cloth" style="font:800 15px/18px Alegreya Sans;width:19px;text-align:center;color:#17141b">{o}</b></div>' for i, o in enumerate(odds))
    pp = "".join(f'<i style="display:inline-block;width:10px;height:10px;transform:rotate(45deg);margin:0 3px;'
                 f'background:{"#efe7d4" if k < pips_on else "transparent"};border:2px solid #efe7d4"></i>' for k in range(2))
    return (f'<div class="abs" style="left:204px;top:664px;width:104px;color:#efe7d4">'
            f'<div style="font:800 21px/1 Alegreya Sans;display:flex;align-items:center;gap:4px">Level {level}</div>'
            f'<div style="margin:5px 0 6px">{pp}</div><div style="display:flex;gap:2px">{sq}</div></div>')


def on_field(a, b):
    return (f'<div class="abs hard" style="left:1150px;top:578px;width:120px;height:70px"><div class="cloth cut" style="height:70px;display:flex;'
            f'flex-direction:column;align-items:center;justify-content:center"><span class="sc" style="font-size:13px">ON FIELD</span>'
            f'<b style="font:800 26px Alegreya Sans;line-height:1">{a} / {b}</b></div></div>')


def bg(src, css="", blur=0):
    f = f"filter:blur({blur}px) brightness(.55) saturate(.7);transform:scale(1.05);" if blur else ""
    return f'<div class="abs" style="inset:0;background:url(../a/{src}) center/cover;{f}{css}"></div>'


def side_panel(uid, stars, stats, ability, bond, sub, top=96):
    name, cost, traits, spr, arms = U[uid]
    tr = "".join(f'<div style="display:flex;align-items:center;gap:6px;font:700 18px Alegreya Sans">{use("trait_"+t+"_1", 22, 26)}'
                 f'{TRAIT_FULL.get(t, TRAIT_NAME[t])}</div>' for t in traits)
    st = "".join(f'<div style="display:flex;justify-content:space-between;font:500 18px Alegreya Sans;border-bottom:1px solid #17141b22">'
                 f'<span>{k}</span><b style="font-weight:800">{v}</b></div>' for k, v in stats)
    return (f'<div class="abs hard" style="left:1000px;top:{top}px;width:274px;z-index:55"><div class="cloth" style="padding:0 0 10px">'
            f'<div style="display:flex;align-items:center;gap:8px;padding:8px 10px;border-left:8px solid {HOUSE.get(uid,"#17141b")};'
            f'box-shadow:inset 0 -2px 0 #17141b33">{use(arms, 32, 38) if arms else ""}<div><div class="gt" style="font-size:28px">{name}</div>'
            f'<div style="font:800 14px Alegreya Sans">{"★" * stars} · your partner</div></div></div>'
            f'<div style="padding:6px 12px;display:flex;flex-direction:column;gap:3px">{tr}</div>'
            f'<div style="padding:2px 12px">{st}</div>'
            f'<div style="padding:6px 12px 0;font:500 16px/1.25 Alegreya Sans"><b>Ability:</b> {ability}</div>'
            f'<div style="margin:8px 12px 0;padding:6px 8px;background:var(--sable);color:#efe7d4;font:700 18px Alegreya Sans;display:flex;align-items:center;gap:6px">'
            f'<i class="hg"></i>{bond}</div><div style="padding:3px 12px 0;font:500 15px Alegreya Sans">{sub}</div></div></div>')


# ============================================================ PREP
def prep(name, *, plate="plate_clear.jpg", night, castle, lose, track=("", "", "", ""), cur=0, state="",
         field=(), ghosts=(), bench=(), temp=None, traits=(), lines=(), more=None, gold=28, l1="", l2="", preview=None,
         level=None, cards=(), pennants=(), seal_kw=None, help_html="", side=None, onf=("1", "3"), extra="", walls=(),
         focus_hex=None, drop=None, fight=False, tag="SHOP", tagpos=(300, 640), help_top=70):
    b = [f'<img class="abs" src="../a/{plate}" style="left:0;top:0;width:1280px;height:800px">', hexes(focus=focus_hex, drop=drop)]
    for g in ghosts:
        r, c, ch = g[:3]
        b.append(unit_at(None, r, c, enemy=True, ghost=not fight, charge=ch, elite=(len(g) > 3 and g[3]),
                         hp=(g[4] if len(g) > 4 else 1.0), stars=(g[5] if len(g) > 5 else 1)))
    for f in field:
        uid, r, c = f[:3]
        kw = f[3] if len(f) > 3 else {}
        b.append(unit_at(uid, r, c, **kw))
    b.append(wall(walls))
    b.append(bench_slots(used_temp=temp is not None))
    for (uid, slot, s) in bench:
        b.append(bench_unit(uid, slot, s))
    if temp:
        b.append(bench_unit(temp, 10, 1))
    if fight:
        b.append('<div class="abs" style="left:0;top:760px;width:1280px;height:40px;background:#17141bf0;box-shadow:0 -3px 0 #3b2a1c"></div>')
        b.append(f'<div class="abs" style="left:14px;top:766px;color:#efe7d4;font:800 22px Alegreya Sans;display:flex;gap:18px;align-items:center">'
                 f'<span>{coin(gold)}</span><span>Level {level[0] if level else 5}</span></div>')
    else:
        b.append(field_tray_bg())
    b.append(top_band(night, castle, lose=lose, track=track, cur=cur, castle_state=state))
    if traits:
        b.append(trait_column(traits, lines, more))
    b.append(on_field(*onf))
    if not fight:
        b.append(purse(gold, l1, l2, preview=preview))
        if level:
            b.append(lvl_block(*level))
        for i, cd in enumerate(cards):
            uid, kw = (cd, {}) if isinstance(cd, str) else cd
            b.append(shop_card(uid, CARD_X[i], **kw))
        for p in pennants:
            b.append(pennant(*p[:3], **(p[3] if len(p) > 3 else {})))
        b.append(seal("START<br>FIGHT", 1166, 678, 106, **(seal_kw or {})))
    b.append(side or side_tab())
    if help_html:
        b.append(help_line(help_html, 0, help_top))
    if tag and not fight:
        b.append(zone_tag(tag, *tagpos))
    b.append(extra)
    return b


# 01 run 1 prep with tip 1 (run 1 hides Level Up, timer and odds; shows gold, shop, Reroll, traits, castle, bench, Start Fight)
RUN1 = dict(night='<span>Night 1</span><span style="opacity:.6">·</span><span>Fight 1 of 6</span>', castle=40, lose=6,
            ghosts=[(3, 2, "i_tshield"), (3, 3, "i_tshield"), (3, 4, "i_tshield"), (2, 3, "i_tshield"), (0, 3, "i_tshield")],
            field=[("isolde", 4, 3, dict(mp=0))], walls=["arms_knight_commander"],
            traits=[trait_banner("royal_guard", 1), trait_banner("knight", 1), trait_banner("cleric", 1)],
            gold=28, l1=f'Lose +{coin(5)}', l2=f'Win +{coin(7)}',
            pennants=[(f'{gl("X")} Reroll · {coin(2)}', 1004, 676), (f'{gl("Y")} Lock', 1004, 724)])
b = prep("01", cards=["hilde", "wren", "tobin", "elodie", "nell"], tag=None, **RUN1)
b.append('<div class="abs" style="left:0;top:0;width:1280px;height:800px;background:rgba(10,8,12,.4);z-index:60;'
         'clip-path:polygon(0 0,1280px 0,1280px 800px,0 800px,0 0,296px 652px,296px 800px,1002px 800px,1002px 652px,296px 652px)"></div>')
b.append('<div class="fwrap" style="left:300px;top:656px;width:698px;height:142px;z-index:61"></div>')
b.append(help_line(f'<span class="sc" style="background:var(--sable);color:#efe7d4;padding:0 6px;font-size:13px">TIP</span>'
                   f'<b>Buy units with gold. They walk onto the field.</b><span style="flex:1"></span>{gl("A")} Got it').replace(
    "box-shadow:0 2px 0 #000a", "box-shadow:0 2px 0 #000a;z-index:62"))
out("01_prep_run1_tip", "", "".join(b))

# 01b same screen after the tip: focus on the first shop card, the help line explains it
b = prep("01b", cards=[("hilde", {"focus": True}), "wren", "tobin", "elodie", "nell"],
         help_html=f'<b>Hilde</b> · {coin(1)} · Knight 1 / 2: one more turns it on<span style="flex:1"></span>{gl("A")} buy · Hold {gl("A")} carry',
         preview=f'{coin(28)} → {coin(27)}', **RUN1)
out("01b_prep_run1", "", "".join(b))

# 02 stress prep: run 6, night 3, big fight (elite) with Bounty on, level 8, 8 on field vs 10, full bench + 10th slot
STRESS_FIELD = [("isolde", 4, 3, dict(stars=2, mp=.5)), ("sera", 4, 2, dict(stars=1, mp=.2)), ("astrid", 4, 4, dict(stars=1, mp=.6)),
                ("greta", 7, 1, dict(stars=2)), ("kes", 7, 5, dict(stars=2, mp=.1)), ("maren", 6, 3, dict(stars=1, mp=.4)),
                ("elodie", 7, 3, dict(stars=2, mp=.7)), ("wren", 6, 0, dict(stars=1))]
STRESS_GHOSTS = [(3, 1, "i_hammer"), (3, 2, "i_hammer"), (3, 3, "i_hammer", True), (3, 4, "i_hammer"), (3, 5, "i_hammer"),
                 (2, 2, "i_hammer"), (2, 4, "i_hammer"), (1, 3, "i_hammer"), (0, 1, "i_hammer"), (0, 5, "i_hammer")]
stress_traits = [trait_banner("mage", 6), trait_banner("knight", 5, up=True), trait_banner("royal_guard", 5),
                 trait_banner("cleric", 3), trait_banner("archer", 3), trait_banner("flame", 3)]
bounty = (f'<div class="abs pen hard2" style="left:1080px;top:100px;width:195px;height:30px;background:var(--gules);color:#efe7d4;'
          f'display:flex;align-items:center;gap:6px;padding:0 16px 0 8px;font:800 17px Alegreya Sans;z-index:56">Bounty · on</div>')
side = side_panel("isolde", 2, [("Health", "1,800"), ("Attack", "78"), ("Armor", "55"), ("Attack speed", "0.75"), ("Mana", "40 / 80")],
                  "taunt, then shield herself (from data)", "Heart 2 · 44 / 100", "+12 this run (max 40)", top=134)
b = prep("02", night='<span>Night 3</span><span style="opacity:.6">·</span><span>Big fight 7 of 7</span>'
         '<span class="sc" style="background:var(--linen);color:var(--sable);padding:0 6px;font-size:15px">×2</span>',
         castle=31, state="DAMAGED", lose=20, track=("−4", "", "", ""), cur=2, field=STRESS_FIELD, ghosts=STRESS_GHOSTS,
         bench=[("wren", 1, 1), ("wren", 2, 1), ("kes", 3, 1), ("elodie", 4, 1), ("maren", 5, 1), ("greta", 6, 1), ("sera", 7, 1),
                ("kes", 8, 1), ("astrid", 9, 1)], temp="elodie",
         traits=stress_traits, more=1,
         lines=['<span class="hg"></span>Isolde: <b style="font-size:20px">3 / 3</b> Knights',
                '<span class="hg"></span>Isolde asks: win with me in the front row · <b style="font-size:20px">0 / 1</b>'],
         gold=34, l1=f'Lose +{coin(5)}', l2=f'Win +{coin(15)}', level=(8, 2, [10, 18, 30, 30, 12]),
         cards=[("wren", {"focus": True, "star2": True, "copies": 2}), ("roland", {"up": True}),
                "zara", "celeste", "agnes"],
         pennants=[(f'{gl("X")} Reroll · {coin(2)}', 1004, 672), (f'{gl("Y")} Lock', 1004, 716),
                   (f'{gl("L2")} Max level', 1004, 760, {"grey": True})],
         seal_kw=dict(ring=.62), side=side + bounty, onf=("8", "8"),
         walls=["arms_knight_commander", "arms_merc_captain", "arms_flame_spellblade", "arms_winter_duchess",
                "arms_court_mage", "arms_royal_physician", "arms_wildfire_scout", "arms_gate_warden"],
         help_html=f'<b>Wren</b> · {coin(1)} · makes Wren ★★ (2 on your bench) · Mage 6: max', preview=f'{coin(34)} → {coin(33)}')
out("02_prep_stress", "", "".join(b))

# 03 prep with a unit in hand: run 2, night 2 fight 2, carrying Kes over a back-row hex
CARRY_FIELD = [("isolde", 4, 3, dict(stars=1)), ("greta", 7, 1, dict(stars=1)), ("elodie", 7, 5, dict(stars=1, mp=.2))]
CARRY_GHOSTS = [(3, 1, "i_hammer"), (3, 3, "i_hammer"), (3, 5, "i_hammer"), (2, 2, "i_hammer"), (2, 4, "i_hammer"), (0, 3, "i_hammer")]
ghost_kes = unit_at("kes", 6, 4).replace('class="spr" src="../a/u_kes.png" style="', 'class="spr" src="../a/u_kes.png" style="opacity:.45;', 1).replace('<div class="plate"', '<div class="plate" hidden', 1)
b = prep("03", night='<span>Night 2</span><span style="opacity:.6">·</span><span>Fight 2 of 7</span>', castle=36, lose=8,
         track=("−4", "", "", ""), cur=1, field=CARRY_FIELD, ghosts=CARRY_GHOSTS, focus_hex=(6, 4),
         traits=[trait_banner("royal_guard", 3), trait_banner("knight", 2), trait_banner("cleric", 2),
                 trait_banner("archer", 2, up=True, delta=1), trait_banner("mage", 2, delta=1), trait_banner("flame", 1, delta=1)],
         gold=19, l1=f'Lose +{coin(5)}', l2=f'Win +{coin(7)}', level=(4, 1, [55, 30, 15, 0, 0]),
         cards=[("kes", {"sold": True}), "hilde", "dario", "magda", "wren"],
         pennants=[(f'{gl("X")} Reroll · {coin(2)}', 1004, 672), (f'{gl("Y")} Lock', 1004, 716), (f'{gl("L2")} Level 5 · {coin(8)}', 1004, 760)],
         onf=("4", "4"), walls=["arms_knight_commander", "arms_merc_captain", "arms_royal_physician", "arms_wildfire_scout"],
         help_html=f'<b>Carrying Kes</b> · Archer 2 / 2 turns on<span style="flex:1"></span>{gl("A")} drop · {gl("B")} put back · Hold {gl("Y")} sell +{coin(2)}',
         tag="FIELD", tagpos=(186, 470), extra=ghost_kes)
b.append('<div class="abs" style="left:650px;top:318px;z-index:70;transform:rotate(-5deg)"><img src="../a/u_kes.png" style="height:124px;'
         'filter:drop-shadow(0 18px 6px #000a) drop-shadow(0 0 1px #000)"></div>')
out("03_prep_carry", "", "".join(b))

# 04 fight (x2), tray drops to a 40 px strip, board and bench stay
FIGHT_FIELD = [("isolde", 3, 3, dict(stars=1, hp=.55, mp=.9)), ("greta", 6, 1, dict(stars=1, hp=.8, mp=.4)),
               ("elodie", 6, 5, dict(stars=1, hp=1, mp=.6)), ("kes", 5, 3, dict(stars=1, hp=.7, mp=.2)), ("wren", 7, 2, dict(stars=1, hp=.9, mp=.5))]
FIGHT_EN = [(2, 3, None, False, .35), (2, 2, None, False, .8), (3, 4, None, False, .6), (1, 4, None, False, 1), (0, 1, None, False, .9)]
dmg = ('<div class="abs" style="left:640px;top:188px;font:800 26px Alegreya Sans;color:#efe7d4;-webkit-text-stroke:5px #17141b;paint-order:stroke;z-index:80">64</div>'
       '<div class="abs" style="left:520px;top:236px;font:800 22px Alegreya Sans;color:#efe7d4;-webkit-text-stroke:5px #17141b;paint-order:stroke;z-index:80">41</div>'
       '<div class="abs" style="left:735px;top:262px;font:800 30px Alegreya Sans;color:#ffd5d5;-webkit-text-stroke:5px #b5262f;paint-order:stroke;z-index:80">126!</div>')
b = prep("04", night='<span>Night 2</span><span style="opacity:.6">·</span><span>Fight 3 of 7</span>'
         '<span class="sc" style="background:var(--linen);color:var(--sable);padding:0 6px;font-size:15px">×2</span>',
         castle=36, lose=8, track=("−4", "", "", ""), cur=1, field=FIGHT_FIELD, ghosts=FIGHT_EN, fight=True, gold=21, level=(5,),
         traits=[trait_banner("royal_guard", 4), trait_banner("archer", 3, up=True), trait_banner("mage", 3), trait_banner("cleric", 2),
                 trait_banner("knight", 2), trait_banner("flame", 1)],
         onf=("5", "5"), walls=["arms_knight_commander", "arms_merc_captain", "arms_gate_warden", "arms_royal_physician", "arms_wildfire_scout"],
         help_html=f'Watching the fight · D-pad: look at a unit<span style="flex:1"></span>Tap {gl("R2")} speed · Hold {gl("R2")} skip', extra=dmg)
out("04_fight", "", "".join(b))


# 05 fight result: win, with bond gain and the why line
def bond_pen(x, y, txt, rose):
    bgc = "background:var(--sable);color:#efe7d4;box-shadow:0 0 0 2px #c9577a,3px 3px 0 #000a" if rose else "background:var(--linen);box-shadow:0 0 0 2px #17141b,3px 3px 0 #000a"
    return (f'<div class="abs ban" style="left:{x}px;top:{y}px;width:50px;height:46px;{bgc};z-index:90;display:flex;justify-content:center;'
            f'padding-top:4px;font:800 18px Alegreya Sans">{txt}</div>')


WIN_FIELD = [("isolde", 4, 3, dict(stars=1, hp=.4, mp=.1)), ("greta", 7, 1, dict(stars=1, hp=.7)), ("elodie", 7, 5, dict(stars=1, hp=.9)),
             ("kes", 5, 4, dict(stars=1, hp=.5)), ("wren", 6, 1, dict(stars=1, hp=.8))]
pens = []
for (uid, r, c, _k) in WIN_FIELD:
    x, y = hx(r, c)
    s = 0.8 + 0.2 * min(1, (y - 244) / 164)
    top = y - 128 * s - 78
    if uid == "isolde":
        pens.append(bond_pen(x - 25, top, '<span class="hg" style="margin-top:3px"></span>+2', True))
    elif uid in ("greta", "elodie"):
        pens.append(bond_pen(x - 25, top, '<span class="hg" style="margin-top:3px"></span>+1', True))
    else:
        pens.append(bond_pen(x - 25, top, "+1", False))
stamp = ('<div class="abs" style="left:60px;top:110px;width:340px;z-index:95;display:flex;flex-direction:column;align-items:center">'
         '<div class="hard" style="transform:rotate(-4deg)"><div class="ban" style="width:300px;height:118px;background:repeating-linear-gradient(0deg,#0000 0 6px,#00000022 6px 8px),var(--azure);'
         'color:#efe7d4;display:flex;flex-direction:column;align-items:center;padding-top:6px"><span class="gt" style="font-size:62px">Won</span>'
         '<div style="display:flex;gap:6px;margin-top:2px">' + "".join(
             f'<i style="width:14px;height:14px;transform:rotate(45deg);background:{"#efe7d4" if k < 2 else "transparent"};border:2px solid #efe7d4"></i>' for k in range(5))
         + '</div></div></div></div>')
why = (f'<div class="abs cloth hard" style="left:330px;top:676px;width:620px;padding:8px 14px;display:flex;align-items:center;gap:12px;z-index:95">'
       f'{use("arms_knight_commander", 34, 40)}<div style="font:500 20px Alegreya Sans"><b>Isolde:</b> "Greta did 38% of your damage."</div>'
       f'<span style="flex:1"></span>{gl("Y")} Tally</div>')
pop = ('<div class="abs" style="left:150px;top:722px;font:800 30px Alegreya Sans;color:#efe7d4;z-index:95;-webkit-text-stroke:4px #17141b;paint-order:stroke">'
       f'+{coin(7)}</div>')
b = prep("05", night='<span>Night 2</span><span style="opacity:.6">·</span><span>Fight 3 of 7</span>', castle=36, lose=None,
         track=("−4", "", "", ""), cur=1, field=WIN_FIELD, ghosts=[], fight=True, gold=28, level=(5,),
         onf=("5", "5"), walls=["arms_knight_commander", "arms_merc_captain", "arms_gate_warden", "arms_royal_physician", "arms_wildfire_scout"],
         help_html=f'Won · bond for every unit that fought<span style="flex:1"></span>{gl("A")} next · {gl("Y")} Tally',
         extra=stamp + why + "".join(pens) + pop)
out("05_result_win", "", "".join(b))

# 06 fight result: loss, after the gate beat (raiders hit the gate, "-7" flies to the castle shield)
raiders = "".join(f'<div class="unit" style="left:{x}px;top:{y}px;height:{h}px;z-index:45"><img class="spr" src="../a/raider.png" style="height:{h}px{";transform:scaleX(-1)" if fl else ""}"></div>'
                  for x, y, h, fl in [(600, 480, 104, False), (690, 478, 106, True), (540, 455, 100, False)])
loss_stamp = ('<div class="abs" style="left:60px;top:110px;width:340px;z-index:95;display:flex;justify-content:center">'
              '<div class="hard" style="transform:rotate(3deg)"><div class="ban" style="width:300px;height:110px;background:repeating-linear-gradient(90deg,#0000 0 6px,#00000026 6px 8px),var(--gules);'
              'color:#efe7d4;display:flex;justify-content:center;padding-top:10px"><span class="gt" style="font-size:62px">Lost</span></div></div></div>')
loss_why = (f'<div class="abs hard" style="left:300px;top:664px;width:680px;z-index:95">'
            f'<div class="sab" style="padding:8px 14px;font:700 20px Alegreya Sans;display:flex;gap:10px;align-items:center">{use("i_castle", 22, 22, "#efe7d4")}3 raiders reached the gate.</div>'
            f'<div class="cloth" style="padding:8px 14px;display:flex;align-items:center;gap:12px">'
            f'<div style="width:58px;height:58px;background:url(../a/card_isolde.jpg) center 15%/cover;box-shadow:0 0 0 2px #17141b;flex:none"></div>'
            f'<div style="font:500 20px/1.25 Alegreya Sans"><b>Isolde:</b> "No one held the front row. Put a Knight there."</div></div></div>')
hit = ('<div class="abs" style="left:600px;top:560px;font:800 40px Alegreya Sans;color:#efe7d4;-webkit-text-stroke:6px #b5262f;paint-order:stroke;z-index:96">−7</div>'
       '<svg class="abs" style="left:640px;top:150px;z-index:94" width="560" height="430"><path d="M10 420 C 140 300, 380 160, 530 10" fill="none" stroke="#efe7d4" stroke-width="3" stroke-dasharray="2 10" stroke-linecap="round"/></svg>')
b = prep("06", night='<span>Night 3</span><span style="opacity:.6">·</span><span>Fight 4 of 7</span>', castle=29, lose=None, state="DAMAGED",
         track=("−4", "", "", ""), cur=2, field=[("elodie", 7, 5, dict(stars=1, hp=.15))], ghosts=[], fight=True, gold=24, level=(6,),
         onf=("6", "6"), walls=["arms_knight_commander", "arms_royal_physician"],
         help_html=f'Lost · the castle took 7<span style="flex:1"></span>{gl("A")} next · {gl("Y")} Tally', extra=raiders + loss_stamp + loss_why + hit)
out("06_result_loss", "", "".join(b))


# ============================================================ HERALDRY CARD TEMPLATE
def hcard(name, *, bgimg="plate_clear.jpg", blur=7, color="var(--azure)", hatch="0deg", kicker="", title="", pic="", text="", flavor="",
          choices=(), seal_txt=None, w=560, x=360, extra="", top_band_html=""):
    ch = ""
    if choices:
        ch = '<div style="display:flex;flex-direction:column;gap:10px;margin-top:14px;align-items:stretch">' + "".join(
            penf("cloth pen", "min-height:46px;display:flex;align-items:center;gap:10px;padding:6px 26px 6px 12px;font:700 20px Alegreya Sans;color:var(--sable)",
                 f"<span>{t}</span>" if not t.startswith("<span class=\"gl") else t, f) for t, f in choices) + '</div>'
    sl = (f'<div class="seal" style="position:absolute;left:50%;bottom:-30px;transform:translateX(-50%);width:96px;height:96px;font-size:15px">'
          f'<span class="gl wide lin" style="height:22px;font-size:12px;margin-bottom:3px">A</span>{seal_txt}</div>') if seal_txt else ""
    card = (f'<div class="abs" style="left:{x}px;top:0;width:{w}px;z-index:20">'
            f'<div class="rod" style="position:relative;width:{w+40}px;margin-left:-20px;top:26px"></div>'
            f'<div style="margin-top:18px;position:relative"><div class="hard" style="position:absolute;inset:0"><div class="ban" style="position:absolute;inset:0;background:repeating-linear-gradient({hatch},#0000 0 6px,#00000022 6px 8px),{color}"></div></div>'
            f'<div style="position:relative;padding:22px 34px 72px;color:#efe7d4">'
            f'<div class="sc" style="font-size:15px;opacity:.9;text-align:center">{kicker}</div>'
            f'<div class="gt" style="font-size:44px;text-align:center;margin:4px 0 12px">{title}</div>'
            f'<div style="display:flex;justify-content:center">{pic}</div>'
            f'<div class="cloth" style="margin-top:14px;padding:12px 16px;color:var(--sable);font:500 21px/1.35 Alegreya Sans">{text}'
            f'{"<div style=margin-top:6px;font-style:italic;font-size:17px;color:#4a4250>" + flavor + "</div>" if flavor else ""}</div>'
            f'{ch}{sl}</div></div></div>')
    out(name, "", bg(bgimg, blur=blur) + top_band_html + card + extra)


tb_night2 = top_band('<span>Night 2</span>', 36, track=("−4", "", "", ""), cur=1)
hcard("07_new_this_run", bgimg="hub.jpg", color="var(--navy)", hatch="0deg", kicker="RUN 2", title="New this run",
      pic=use("i_standard", 64, 64, "#efe7d4"),
      text=(f'<div style="display:flex;gap:10px;align-items:center;margin-bottom:8px">{use("i_castle",26,26)}<span><b>Hire:</b> pay {coin(5)} in the day for a 2★ unit tonight.</span></div>'
            f'<div style="display:flex;gap:10px;align-items:center">{gl("L2")}<span><b>Level Up:</b> pay gold for 1 more unit on the field.</span></div>'),
      choices=[(f'{gl("A")} Got it', True)])
hcard("08_night_start", color="var(--vert)", hatch="45deg", kicker="TONIGHT", title="Night 2", top_band_html=tb_night2,
      pic=use("trait_archer_1", 70, 84),
      text=(f'<b>Hunter\'s Moon:</b> +1 Archer tonight.<div style="margin-top:6px;display:flex;gap:8px;align-items:center">{use("i_hammer",22,22)}'
            f'<span><b>Engineers:</b> slow, armored.</span></div><div style="margin-top:6px;display:flex;gap:8px;align-items:center">{use("i_helm",22,22)}'
            f'<span><b>Big fight:</b> a boss.</span></div>'),
      choices=[(f'{gl("A")} Got it', True)],
      extra=('<div class="abs" style="left:980px;top:560px;width:160px;text-align:center;z-index:30"><img src="../a/u_isolde.png" style="height:160px;'
             'filter:drop-shadow(0 0 1px #000)"><div class="cloth sc" style="font-size:13px;margin-top:2px">ON YOUR BENCH</div></div>'))
hcard("09_midnight_bonus", color="var(--sable)", kicker="MIDNIGHT BONUS", title="The steward found…", top_band_html=tb_night2,
      pic=('<div class="cloth hard2 shieldc" style="width:70px;height:84px;display:flex;align-items:center;justify-content:center">'
           f'{use("i_steward", 44, 44, "#17141b")}</div>'),
      text="3 free rerolls tonight.", flavor="\"Dice from the guard room. Don't ask.\"",
      choices=[(f'{gl("A")} Got it', True)], w=520, x=380)
hcard("10_perk_pick", bgimg="hub.jpg", color="var(--azure)", kicker="DAWN · DAY 3 · PICK 1 FOR THIS RUN", title="Isolde's oath",
      pic=f'<div style="width:120px;height:120px;background:url(../a/card_isolde.jpg) center 18%/cover;box-shadow:0 0 0 3px #efe7d4,4px 5px 0 #000b"></div>',
      text="Pick how Isolde fights for the rest of this run.",
      choices=[(f'<b>Front Oath</b>: +25% health in the front row.', True),
               (f'<b>Last Stand</b>: under 30% health, 40% less damage for 3 s, once a fight.', False)], seal_txt="PICK")
hcard("11_event", bgimg="hub.jpg", color="var(--murrey)", hatch="90deg", kicker="EVENT · DAY 2", title="Travelling Merchant",
      pic=('<div style="width:300px;height:130px;background:url(../a/hub.jpg) 30% 40%/700px;box-shadow:0 0 0 3px #efe7d4,4px 5px 0 #000b;position:relative">'
           '<span class="sc" style="position:absolute;right:4px;bottom:2px;font-size:11px;color:#fff9">PICTURE IN L5</span></div>'),
      text=f"Pay {coin(6)} for +1 start level tonight (max 7).", flavor="A caravan with fresh recruits and a hungry purse.",
      choices=[(f'Pay {coin(6)} · start level 5 → 6', True), ('No thanks', False)],
      extra=purse(23, "Tonight +" + coin(8) + " pay", "", top=662))


# ============================================================ BOSS INTRO
mal = ('<div class="abs" style="left:430px;top:0;width:420px;z-index:20"><div class="rod" style="position:relative;width:460px;margin-left:-20px;top:20px"></div>'
       '<div class="hard" style="margin-top:12px"><div class="ban" style="height:330px;background:linear-gradient(90deg,#17141b 0 50%,#b5262f 50%);'
       'display:flex;flex-direction:column;align-items:center;padding-top:30px;color:#efe7d4;position:relative">'
       '<div style="width:130px;height:156px;background:#efe7d4;display:flex;align-items:center;justify-content:center" class="shieldc">'
       f'{use("i_helm", 92, 92, "#17141b")}</div>'
       '<div class="gt" style="font-size:40px;margin-top:16px;text-shadow:3px 3px 0 #000">Vex the Night Hunter</div>'
       '<div class="sc" style="font-size:15px;margin-top:4px;text-shadow:2px 2px 0 #000">UNDER LORD MALGRAVE\'S BANNER</div></div></div></div>')
part = ('<div class="abs hard" style="left:900px;top:430px;width:150px;z-index:20"><div class="ban" style="height:250px;background:repeating-linear-gradient(0deg,#0000 0 6px,#00000022 6px 8px),var(--azure);'
        f'display:flex;justify-content:center;padding-top:20px">{use("arms_knight_commander", 96, 115)}</div></div>')
sub = (f'<div class="abs" style="left:240px;top:420px;width:640px;z-index:30;display:flex;flex-direction:column;gap:10px">'
       f'<div class="sab" style="padding:10px 16px;font:500 22px/1.3 Alegreya Sans;box-shadow:0 0 0 2px #b5262f"><b>Lord Malgrave:</b> "Your walls are thinner than your hope."</div>'
       f'<div class="cloth" style="padding:10px 16px;font:500 20px/1.3 Alegreya Sans;display:flex;gap:10px;align-items:center">{use("i_helm",26,26)}'
       f'<span><b>Vex:</b> jumps your highest-cost unit at 3 s.</span></div>'
       f'<div class="cloth" style="padding:8px 16px;font:700 19px Alegreya Sans;display:flex;gap:10px;align-items:center">'
       f'<span style="width:16px;height:16px;background:#17141b;display:inline-block"></span>Bounty: off · change it in prep</div></div>')
out("12_boss_intro", "", '<img class="abs" src="../a/plate_moon.jpg" style="left:0;top:0;width:1280px;height:800px">'
    '<div class="abs" style="inset:0;background:linear-gradient(#0000 30%,#0008)"></div>'
    + top_band('<span>Night 2</span><span style="opacity:.6">·</span><span>Big fight</span>', 31, lose=13, track=("−4", "", "", ""), cur=1)
    + mal + part + sub + pennant(f'{gl("A")} To the prep', 1050, 740, w=210))


# ============================================================ RELIC PICK + NIGHT END
def relic(x, title, txt, icon, color, focus=False, buy=False, h=360):
    lift = "transform:translateY(16px);" if focus else ""
    fr = '<div class="fwrap" style="left:-8px;top:-8px;right:-8px;bottom:-8px"></div>' if focus else ""
    tag = '<div class="cloth sc" style="position:absolute;top:10px;right:10px;font-size:12px;padding:1px 6px">BUY</div>' if buy else ""
    return (f'<div class="abs" style="left:{x}px;top:46px;width:270px;{lift}z-index:20"><div class="hard"><div class="ban" style="position:relative;height:{h}px;background:repeating-linear-gradient(0deg,#0000 0 6px,#00000022 6px 8px),{color};'
            f'padding:22px 18px 0;color:#efe7d4;display:flex;flex-direction:column;align-items:center">{tag}'
            f'<div class="cloth shieldc" style="width:84px;height:100px;display:flex;align-items:center;justify-content:center">{use(icon, 54, 54, "#17141b")}</div>'
            f'<div class="gt" style="font-size:34px;margin:12px 0 10px;text-align:center">{title}</div>'
            f'<div class="cloth" style="color:#17141b;padding:10px 12px;font:500 20px/1.3 Alegreya Sans;width:100%">{txt}</div></div></div>{fr}</div>')


relics = (relic(190, "Fletchers' Guild", "Archers cost 1 less in the shop (min 1).", "i_up", "var(--vert)", buy=True)
          + relic(505, "Field Medic", "Each Cleric's first heal in a fight is doubled.", "trait_cleric_1", "var(--navy)", focus=True)
          + relic(820, "Iron Wall", "Your front row takes 10% less damage.", "i_tshield", "var(--murrey)"))
out("13_relic_pick", "", bg("plate_clear.jpg", blur=7) + '<div class="abs rod" style="left:160px;top:40px;width:960px;z-index:25"></div>' + relics
    + '<div class="abs cloth sc hard2" style="left:500px;top:470px;width:280px;text-align:center;padding:4px;font-size:16px;z-index:30">PICK 1 RELIC FOR THIS RUN</div>'
    + help_line(f'<b>Field Medic</b> · you have 3 Clerics (Isolde, Elodie, Maren)<span style="flex:1"></span>{gl("A")} pick', 0, 740, 1280))


def castle_shield(n, state="CASTLE"):
    return ('<div class="abs hard" style="left:1162px;top:4px;width:100px;height:120px"><div class="shieldc" style="width:100px;height:120px;background:var(--gules);display:flex;flex-direction:column;align-items:center;padding-top:12px;color:#efe7d4">'
            + use("i_castle", 22, 22, "#efe7d4") + f'<b style="font:800 44px Alegreya Sans;line-height:1">{n}</b><span class="sc" style="font-size:13px">{state}</span></div></div>')


ne_rows = [("Night held", 5), ("Boss beaten", 5), ("Bench sold", 9)]
ne = (f'<div class="abs" style="left:300px;top:0;width:680px;z-index:20"><div class="rod" style="position:relative;width:720px;margin-left:-20px;top:24px"></div>'
      f'<div class="hard" style="margin-top:16px"><div class="ban" style="background:repeating-linear-gradient(0deg,#0000 0 6px,#00000022 6px 8px),var(--azure);padding:20px 34px 84px;color:#efe7d4;position:relative">'
      f'<div class="gt" style="font-size:48px;text-align:center">Night 2 held</div>'
      f'<div style="display:flex;justify-content:center;gap:8px;margin:12px 0">' +
      "".join(f'<div style="position:relative;width:46px;height:54px"><svg width="46" height="54"><path d="M2 2H44V28C44 42 32 50 23 53C14 50 2 42 2 28Z" fill="{f}" stroke="#efe7d4" stroke-width="2"/></svg>'
              f'<b style="position:absolute;left:0;right:0;top:10px;text-align:center;font:800 18px Alegreya Sans;color:{tc}">{t}</b></div>'
              for f, t, tc in [("#efe7d4", "−4", "#17141b"), ("#efe7d4", "", "#17141b"), ("#17141b88", "3", "#efe7d4"), ("#17141b88", "4", "#efe7d4")])
      + '</div><div class="cloth" style="color:#17141b;padding:6px 18px">' +
      "".join(f'<div style="display:flex;justify-content:space-between;font:700 22px/1.7 Alegreya Sans;border-bottom:1px solid #17141b22"><span>{k}</span><b>+{coin(v)}</b></div>' for k, v in ne_rows)
      + '<div style="font:800 22px/1.8 Alegreya Sans">Run saved. Good place to stop.</div></div>'
      f'<div style="display:flex;gap:14px;align-items:center;margin-top:14px"><div style="width:84px;height:84px;flex:none;background:url(../a/card_isolde.jpg) center 15%/cover;box-shadow:0 0 0 3px #efe7d4"></div>'
      f'<div class="sab" style="padding:10px 14px;font:500 20px/1.3 Alegreya Sans;box-shadow:0 0 0 2px #efe7d4"><b>Isolde:</b> "Two nights. The wall still stands. So do you."</div></div>'
      f'</div></div></div>')
out("14_night_end", "", bg("plate_clear.jpg", blur=6) + ne + castle_shield(36)
    + pennant(f'{gl("B")} Quit to Menu', 20, 740, w=200)
    + seal("NEXT<br>DAY", 1130, 650, 120, glyph="A", focus=True))


# ============================================================ DAWN: SEALED LETTERS
def letter(x, y, who, seal_sym, seal_bg, focus=False):
    lift = "transform:translateY(-6px);" if focus else ""
    fr = '<div class="fwrap" style="left:-8px;top:-8px;right:-8px;bottom:-8px"></div>' if focus else ""
    return (f'<div class="abs" style="left:{x}px;top:{y}px;width:250px;height:170px;{lift}">'
            f'<div class="cloth hard" style="position:absolute;inset:0">'
            f'<svg style="position:absolute;inset:0" width="250" height="170"><path d="M0 0L125 92L250 0" fill="none" stroke="#17141b33" stroke-width="2"/>'
            f'<path d="M0 170L105 78M250 170L145 78" stroke="#17141b22" stroke-width="2"/></svg></div>'
            f'<div style="position:absolute;left:89px;top:56px;width:72px;height:72px;border-radius:50%;background:radial-gradient(circle at 38% 34%,#ffffff22 0 30%,#00000044 100%),{seal_bg};'
            f'box-shadow:inset 0 0 0 4px #0003,3px 4px 0 #000a;display:flex;align-items:center;justify-content:center">{seal_sym}</div>'
            f'<div style="position:absolute;left:0;right:0;bottom:8px;text-align:center;font:800 20px Alegreya Sans">{who}</div>{fr}</div>')


letters = (letter(140, 170, "Hilde", use("trait_knight_1", 34, 41), "#2c5aa8", focus=True)
           + letter(420, 170, "Kes", use("arms_wildfire_scout", 38, 46), "#2d7a4c")
           + letter(700, 170, "Dario", use("trait_archer_1", 34, 41), "#2d7a4c")
           + letter(140, 380, "Wren", use("arms_gate_warden", 38, 46), "#1f2e5a")
           + letter(420, 380, "Nell", use("trait_archer_1", 34, 41), "#2d7a4c")
           + letter(700, 380, "Ottilie", use("trait_cleric_1", 34, 41), "#7b2d4f"))
tray = ('<div class="abs" style="left:110px;top:120px;width:870px;height:470px;background:#1d1920;box-shadow:inset 0 0 0 3px #3b2a1c,inset 0 0 40px #000,6px 8px 0 #000a"></div>')
side_l = (f'<div class="abs" style="left:1010px;top:150px;width:240px;color:#efe7d4;display:flex;flex-direction:column;gap:10px">'
          f'<div class="gt" style="font-size:40px">Dawn</div><div style="font:700 20px Alegreya Sans">Day 3 · 8 letters wait</div>'
          f'<div class="sab" style="padding:8px 10px;box-shadow:0 0 0 2px #efe7d4;font:700 18px Alegreya Sans;display:flex;gap:8px;align-items:center">{gl("R1",True)} +2 more</div>'
          f'<div style="font:500 17px/1.3 Alegreya Sans;color:#efe7d4cc">Unread letters stay sealed on their Gallery page.</div></div>')
out("15_letters_tray", "", bg("hub.jpg", blur=8) + tray + letters + side_l
    + help_line(f'<b>Hilde</b> wrote to you · step 1 of 2<span style="flex:1"></span>{gl("A")} break the seal · {gl("R1")} next page · {gl("B")} to the castle', 0, 740, 1280))

lt = (f'<div class="abs cloth hard" style="left:250px;top:70px;width:780px;padding:34px 46px 30px">'
      f'<div style="display:flex;align-items:center;gap:14px">{use("trait_knight_1", 44, 53)}<div class="gt" style="font-size:52px">Hilde</div>'
      f'<span style="flex:1"></span><span class="sc" style="font-size:14px">GATE SPEARMAN · STEP 1 OF 2</span></div>'
      f'<div style="height:2px;background:#17141b33;margin:14px 0 16px"></div>'
      f'<div style="font:500 22px/1.45 Alegreya Sans">My lord. Third night on the gate and my spear arm aches like an old dog. '
      f'You stood two posts from me when the shields broke. I saw. Next time, stand one post closer. I will keep them off you.</div>'
      f'<div style="display:flex;flex-direction:column;gap:12px;margin-top:22px">'
      + penf("sab pen", "padding:10px 30px 10px 14px;font:700 21px Alegreya Sans", '"Deal. One post closer."', True) +
      f'<div class="sab pen hard2" style="padding:10px 30px 10px 14px;font:700 21px Alegreya Sans">"Rest that arm. That is an order."</div></div></div>'
      f'<div class="abs" style="left:578px;top:6px;width:124px;height:66px;overflow:hidden"><div style="width:124px;height:124px;border-radius:50%;margin-top:-58px;'
      f'background:#2c5aa8;box-shadow:inset 0 0 0 5px #0003"></div></div>')
out("16_letter_open", "", bg("hub.jpg", blur=8) + lt
    + help_line(f'Pick a reply. Both are fine.<span style="flex:1"></span>{gl("A")} reply · {gl("B")} leave', 0, 740, 1280))


# ============================================================ TALK SCENE
def talk(name, lines, replies=None):
    her = ('<div class="abs" style="left:704px;top:0;width:576px;height:800px;overflow:hidden">'
           '<div class="abs" style="left:40px;top:0;width:460px;height:800px;background:repeating-linear-gradient(0deg,#0000 0 7px,#00000022 7px 9px),var(--azure);'
           'clip-path:polygon(0 0,100% 0,100% 100%,50% calc(100% - 40px),0 100%)"></div>'
           '<img class="abs" src="../a/talk_isolde.png" style="left:10px;top:26px;height:1060px;filter:drop-shadow(6px 0 0 #17141b)"></div>')
    rep = ""
    if replies:
        rep = '<div style="display:flex;flex-direction:column;gap:10px;margin-top:14px">' + "".join(
            penf("sab pen", "padding:10px 30px 10px 14px;font:700 21px Alegreya Sans", t, f) for t, f in replies) + '</div>'
    box = (f'<div class="abs" style="left:60px;bottom:70px;width:640px;z-index:20">'
           f'<div class="cloth hard2" style="display:inline-flex;align-items:center;gap:8px;padding:4px 14px 4px 8px;border-left:10px solid #2c5aa8">'
           f'{use("arms_knight_commander", 28, 34)}<span class="gt" style="font-size:34px">Isolde Varn</span></div>'
           f'<div class="cloth hard" style="padding:16px 20px;font:500 22px/1.45 Alegreya Sans;margin-top:6px">{"".join(lines)}</div>{rep}</div>')
    top = (f'<div class="abs" style="left:60px;top:24px;color:#efe7d4"><span class="sc" style="font-size:15px">DAWN · DAY 3 · HEART 2</span></div>')
    legend = (f'<div class="abs" style="left:60px;top:752px;display:flex;gap:16px;color:#efe7d4;font:700 17px Alegreya Sans;align-items:center">'
              f'<span>{gl("L1")} Log</span><span>{gl("X")} Auto</span><span>Hold {gl("Y")} Skip</span><span>{gl("B")} Leave</span></div>')
    out(name, "", bg("day0.jpg", blur=8) + her + top + box + legend)


talk("17_talk", ['"You held the east side all night. Most lords watch from the keep. You stood in the mud with us."',
                 '<div style="margin-top:8px">"The men noticed. So did I."</div>'],
     replies=[('"I won\'t ask you to do what I won\'t."', True), ('"Mud washes off. Walls don\'t rebuild."', False)])
talk("18_talk_after_reply", ['<div style="color:#4a4250;font-size:18px;margin-bottom:6px"><b>You:</b> "I won\'t ask you to do what I won\'t."</div>',
                             '"Then don\'t make me watch you bleed for it."',
                             f'<div style="margin-top:8px;display:flex;justify-content:flex-end">{gl("A")}</div>'])


# ============================================================ HEART CG FRAME + CONTENT PACK OFF
cg = ('<div class="abs" style="inset:0;background:url(../a/day0.jpg) center/cover;filter:brightness(.6) blur(2px)"></div>'
      '<img class="abs" src="../a/talk_isolde.png" style="left:330px;top:40px;height:1200px;filter:brightness(.9)">'
      '<div class="abs" style="inset:0;box-shadow:inset 0 0 160px 40px #000c"></div>'
      '<div class="abs cloth sc" style="left:20px;top:20px;padding:3px 10px;font-size:13px">HEART 3 CG · STAND-IN PICTURE (PAINTED IN L5)</div>'
      f'<div class="abs" style="left:60px;bottom:60px;width:700px"><div class="cloth hard2" style="display:inline-flex;align-items:center;gap:8px;padding:4px 14px 4px 8px;border-left:10px solid #2c5aa8">'
      f'{use("arms_knight_commander", 28, 34)}<span class="gt" style="font-size:34px">Isolde Varn</span></div>'
      f'<div class="cloth hard" style="padding:14px 20px;font:500 22px/1.45 Alegreya Sans;margin-top:6px">"Leave the armor by the door. Tonight nobody needs a Knight-Commander."</div></div>'
      f'<div class="abs" style="right:30px;bottom:24px;display:flex;gap:14px;color:#efe7d4;font:700 17px Alegreya Sans"><span>{gl("A")} next</span><span>{gl("X")} Auto</span><span>{gl("B")} Leave</span></div>')
out("19_heart_cg", "", cg)
off = (f'<div class="abs" style="inset:0;background:repeating-linear-gradient(0deg,#0000 0 7px,#00000026 7px 9px),#1d3a70"></div>'
       f'<div class="abs" style="inset:0;background:radial-gradient(transparent 30%,#000a)"></div>'
       f'<div class="abs" style="left:0;right:0;top:200px;display:flex;flex-direction:column;align-items:center;gap:18px;color:#efe7d4">'
       f'{use("arms_knight_commander", 120, 144)}<div class="gt" style="font-size:52px">The night is theirs.</div>'
       f'<div style="font:500 22px Alegreya Sans;opacity:.9">Isolde · Heart 3</div></div>'
       f'<div class="abs cloth" style="left:390px;top:640px;width:500px;padding:8px 14px;font:500 17px/1.3 Alegreya Sans;text-align:center">'
       f'Adult content is off. This scene plays its safe version.</div>'
       f'<div class="abs" style="right:30px;bottom:24px;display:flex;gap:14px;color:#efe7d4;font:700 17px Alegreya Sans"><span>{gl("A")} next</span></div>')
out("20_heart_pack_off", "", off)


# ============================================================ HEART REACHED (calm screen)
q = ('<svg width="190" height="228" viewBox="0 0 100 120"><defs><clipPath id="hq"><path d="M2 2 H98 V56 C98 92 68 110 50 118 C32 110 2 92 2 56 Z"/></clipPath></defs>'
     '<g clip-path="url(#hq)"><rect width="100" height="120" fill="#17141b"/>'
     '<rect x="0" y="0" width="50" height="60" fill="#2c5aa8"/><rect x="50" y="0" width="50" height="60" fill="#efe7d4"/>'
     '<rect x="0" y="60" width="50" height="60" fill="#2c5aa8"/></g>'
     '<path d="M50 0V120M0 60H100" stroke="#efe7d4" stroke-width="1.5"/>'
     '<g transform="translate(25 40) scale(.78)" fill="none" stroke="#efe7d4" stroke-width="2.5"><path d="M12 60V24H8V8h9v7h7V8h16v7h7V8h9v16h-4v36H38V48a6 6 0 0 0-12 0v12z"/></g>'
     '<path d="M2 2 H98 V56 C98 92 68 110 50 118 C32 110 2 92 2 56 Z" fill="none" stroke="#17141b" stroke-width="4"/>'
     '<circle cx="75" cy="88" r="13" fill="#c9577a" stroke="#8e3a55" stroke-width="2"/></svg>')
hr = (f'<div class="abs" style="left:440px;top:0;width:400px;z-index:20"><div class="hard"><div class="ban" style="height:560px;background:repeating-linear-gradient(0deg,#0000 0 7px,#00000022 7px 9px),var(--azure);'
      f'display:flex;flex-direction:column;align-items:center;padding-top:60px;color:#efe7d4">{q}'
      f'<div class="gt" style="font-size:52px;margin-top:16px">Isolde</div><div style="font:800 26px Alegreya Sans;margin-top:6px"><i class="hg"></i>Heart 3 · Plays at dawn</div>'
      f'</div></div></div>'
      f'<div class="abs sab" style="left:300px;top:600px;width:680px;padding:10px 16px;font:500 22px Alegreya Sans;box-shadow:0 0 0 2px #c9577a;text-align:center;z-index:30">'
      f'<b>Isolde:</b> "Come find me at dawn. Don\'t be late, my lord."</div>')
out("21_heart_reached", "", bg("plate_clear.jpg", blur=8) + hr + f'<div class="abs" style="right:30px;bottom:24px;color:#efe7d4;font:700 17px Alegreya Sans">{gl("A")} skip</div>')


# ============================================================ DAY HUB: CASTLE TAB + UNITS TAB
def dawn_card(top=90):
    rows = [(use("trait_archer_1", 26, 31), '<b>Tonight:</b> +1 Archer · Engineers · big fight: a boss'),
            (use("i_helm", 24, 24), 'Elite: their rule ×2'),
            ('<span class="hg" style="font-size:22px"></span>', 'Isolde asks: win with me in the front row'),
            (use("i_castle", 24, 24), 'Last night: lost 4 · Strong')]
    r = "".join(f'<div style="display:flex;gap:10px;align-items:center;font:500 18px/1.25 Alegreya Sans;padding:5px 0;border-bottom:1px solid #17141b22">{i}<span>{t}</span></div>' for i, t in rows)
    return (f'<div class="abs hard" style="left:880px;top:{top}px;width:390px;z-index:30"><div class="cloth" style="padding:8px 14px 10px;border-top:8px solid var(--sable)">'
            f'<div class="gt" style="font-size:30px">Day 2</div>{r}</div></div>')


def hub_top():
    return (top_band('', 36, track=("−4", "", "", ""), cur=1).split('<div class="abs sab" style="left:390px')[0].replace('left:14px;top:10px', 'left:540px;top:8px')
            + castle_shield(36).replace('left:1162px;top:4px;', 'left:1162px;top:2px;transform:scale(.7);transform-origin:100% 0;'))

def tabs(active):
    t = []
    for k, g in [("Castle", "L1"), ("Units", "R1")]:
        on = k == active
        t.append(f'<div class="{"cloth" if on else "sab"} pen hard2" style="height:44px;display:flex;align-items:center;gap:8px;padding:0 24px 0 10px;font:800 20px Alegreya Sans;'
                 f'{"" if on else "box-shadow:inset 0 0 0 2px #efe7d4"}">{gl(g, not on)}{k}</div>')
    return f'<div class="abs" style="left:14px;top:14px;display:flex;gap:8px;z-index:30">{"".join(t)}</div>'


def hub_purse(preview=None, help_html="", help_top=628):
    return (f'<div class="abs" style="left:0;top:660px;width:560px;height:140px;background:linear-gradient(90deg,#17141bf2 70%,#17141b00)"></div>'
            + help_line(help_html, 0, help_top, 860)
            + purse(37, f'Tonight +{coin(8)} pay', f'{coin(12)} stays home', top=664, preview=preview))


def start_night(focus=False):
    return (seal("START<br>NIGHT", 1150, 664, 116, focus=focus)
            + f'<div class="abs sab" style="left:850px;top:774px;width:300px;padding:2px 10px;font:700 17px Alegreya Sans;text-align:right">Carry {coin(25)} · {coin(12)} stays home</div>')


def place(x, y, txt, focus=False):
    return (f'<div class="abs cloth penL hard2" style="left:{x}px;top:{y}px;padding:4px 10px 4px 20px;font:700 17px Alegreya Sans;'
            f'z-index:25;{"transform:translateY(-6px);" if focus else ""}">{txt}</div>')


iso_hub = ('<img class="abs" src="../a/hub.jpg" style="left:0;top:0;width:1280px;height:800px">'
           '<div class="abs" style="left:450px;top:290px;z-index:20"><div style="width:110px;height:24px;border-radius:50%;border:3px solid #f3d27a;position:absolute;left:-12px;top:166px"></div>'
           '<img src="../a/u_isolde.png" style="height:180px;filter:drop-shadow(0 0 1.5px #000)"></div>')
panel = (f'<div class="abs hard" style="left:880px;top:340px;width:390px;z-index:30"><div class="ban" style="height:260px;background:repeating-linear-gradient(0deg,#0000 0 7px,#00000022 7px 9px),var(--azure);'
         f'padding:14px 18px;color:#efe7d4"><div style="display:flex;align-items:center;gap:10px">{use("arms_knight_commander", 40, 48)}<div class="gt" style="font-size:34px">Isolde</div></div>'
         f'<div class="cloth" style="color:#17141b;margin-top:10px;padding:8px 12px;font:500 19px/1.3 Alegreya Sans"><b>Hang Out</b> · {coin(3)}<br>'
         f'<i class="hg"></i>Heart 2 · 44 → 50 / 100<br>Tonight: Rested, +20 mana every fight</div></div></div>')
out("22_hub_castle", "", iso_hub + tabs("Castle") + hub_top() + dawn_card() + panel
    + place(420, 248, f'<b>Isolde</b> · Hang Out · {coin(3)}', True)
    + '<div class="fwrap" style="left:426px;top:280px;width:150px;height:200px"></div>'
    + place(110, 330, f'Treasury · Build {coin(9)}') + place(330, 470, f'Barracks · Build {coin(18)}')
    + place(620, 165, f'Chapel · Build {coin(10)}') + place(905, 610, f'Gate · Heal {coin(5)} · 36 → 40')
    + hub_purse(preview=f'{coin(37)} → {coin(34)}', help_html=f'<b>Isolde</b> · Hang Out {coin(3)} · Heart 2 · 44 / 100<span style="flex:1"></span>{gl("A")} buy')
    + start_night())


def urow(y, uid, name, sub, bond, tonight, hire, hang, focus=None, partner=False):
    art = CARD_ART.get(uid)
    pic = (f'<div style="width:56px;height:56px;flex:none;background:url(../a/{art}) center 15%/cover;box-shadow:0 0 0 2px #17141b"></div>' if art else
           f'<div class="nart" style="width:56px;height:56px;flex:none;position:relative">{use("trait_"+U[uid][2][1]+"_1", 30, 36)}</div>')

    def pn(t, k):
        f = focus == k
        return penf("sab pen", f'padding:6px 22px 6px 10px;font:800 17px Alegreya Sans;white-space:nowrap;{"opacity:.45;" if t=="—" else ""}', t, f)
    edge = f"border-left:8px solid {HOUSE[uid]};" if uid in HOUSE else "border-left:8px solid #17141b55;"
    ptag = ' <span class="sc" style="font-size:12px;background:#17141b;color:#efe7d4;padding:0 5px">PARTNER</span>' if partner else ""
    return (f'<div class="abs cloth hard2" style="left:20px;top:{y}px;width:840px;height:76px;display:flex;align-items:center;gap:12px;padding:0 12px;{edge}">'
            f'{pic}<div style="width:250px"><div style="font:800 20px Alegreya Sans">{name}{ptag}</div>'
            f'<div style="font:500 15px Alegreya Sans">{sub}</div></div>'
            f'<div style="width:230px"><div style="font:700 17px Alegreya Sans;display:flex;align-items:center;gap:4px">{bond}</div>'
            f'<div style="font:500 15px Alegreya Sans">{tonight}</div></div><span style="flex:1"></span>{pn(hire,1)}{pn(hang,2)}</div>')


rows = [("isolde", "Isolde Varn", "Royal Guard · Knight · Cleric", '<i class="hg"></i>Heart 2 · 44 / 100', "Tonight: Rested, +20 mana", "—", f"Hang Out · {coin(3)}", None, True),
        ("greta", "Greta Rook", "Royal Guard · Archer · Knight", '<i class="hg"></i>Heart 0 · 12 / 100', "Fights beside you: +2 in the shop", "—", f"Hang Out · {coin(3)}", None, False),
        ("nell", "Nell Cooper", "Royal Guard · Archer", "Step 1 · 8 / 20", "Tonight: a 2★ Nell on the bench", f"Hire 2★ · {coin(5)}", f"Hang Out · {coin(3)}", 1, False),
        ("dario", "Dario Venn", "Order of the Flame · Archer", "Step 1 · 3 / 20", "Tonight: a 2★ Dario on the bench", f"Hire 2★ · {coin(8)}", f"Hang Out · {coin(3)}", None, False),
        ("kes", "Kestrel Dunmore", "Order of the Flame · Archer · Mage", "14 / 100 · Story coming soon", "Tonight: a 2★ Kes on the bench", f"Hire 2★ · {coin(8)}", f"Hang Out · {coin(3)}", None, False),
        ("wren", "Wren Halloway", "Royal Guard · Mage · Archer", "20 / 100 · Story coming soon", "Tonight: a 2★ Wren on the bench", f"Hire 2★ · {coin(5)}", f"Hang Out · {coin(3)}", None, False)]
ut = "".join(urow(100 + i * 84, *r[:7], focus=r[7], partner=r[8]) for i, r in enumerate(rows))
out("23_units_tab", "", bg("hub.jpg", blur=8) + tabs("Units") + hub_top() + dawn_card() + ut
    + '<div class="abs sab" style="left:20px;top:606px;width:840px;padding:2px 12px;font:700 15px Alegreya Sans">Archers first: tonight is +1 Archer · 14 more below · right stick: jump 5 rows</div>'
    + hub_purse(preview=f'{coin(37)} → {coin(32)}', help_html=f'<b>Hire Nell</b> · {coin(5)} · a 2★ Nell on tonight\'s bench, sells for {coin(3)}<span style="flex:1"></span>{gl("A")} buy', help_top=634)
    + start_night())


# ============================================================ ROLL OF ARMS
def ra_shield(label, price, bought=False, can=False, need=None, focus=False, sym=None, color="#2c5aa8"):
    if bought:
        body = f'<div class="shieldc" style="width:90px;height:108px;background:repeating-linear-gradient(0deg,#0000 0 6px,#00000022 6px 8px),{color};display:flex;align-items:center;justify-content:center">{use(sym or "i_castle", 46, 46, "#efe7d4")}</div>'
        foot = '<div class="sc" style="font-size:13px;color:#efe7d4">BOUGHT</div>'
    else:
        body = (f'<div class="shieldc" style="position:relative;width:90px;height:108px;background:#17141b;display:flex;align-items:center;justify-content:center">'
                f'<svg width="90" height="108" style="position:absolute;left:0;top:0"><path d="M2 2 H88 V50 C88 83 61 99 45 106 C29 99 2 83 2 50 Z" fill="none" stroke="#efe7d4" stroke-width="2" stroke-dasharray="5 4"/></svg>'
                f'{use(sym or "i_castle", 40, 40, "#efe7d466")}</div>')
        foot = (f'<div style="font:800 17px Alegreya Sans;color:#efe7d4">{use("i_key", 16, 16, "#7fa6e6")} {price}</div>'
                f'<div style="font:700 14px Alegreya Sans;color:#efe7d4cc">{"can buy" if can else ("need " + str(need) + " more" if need else "")}</div>')
    lift = "transform:translateY(-6px);" if focus else ""
    fr = '<div class="fwrap" style="left:-8px;top:-8px;right:-8px;bottom:-8px"></div>' if focus else ""
    return (f'<div style="position:relative;width:110px;display:flex;flex-direction:column;align-items:center;gap:3px;{lift}">{body}'
            f'<div style="font:700 15px/1.1 Alegreya Sans;color:#efe7d4;text-align:center">{label}</div>{foot}{fr}</div>')


ra_rows = [
    ("Castle Works", [("Walls 1", 40, True, "i_castle"), ("Walls 2", 80, False, "i_castle"), ("Reserve", 60, False, "i_seal"),
                      ("Tithe 1", 40, True, "i_seal"), ("Tithe 2", 70, False, "i_seal"), ("Drill Yard 1", 90, False, "i_axe"), ("Drill Yard 2", 130, False, "i_axe")]),
    ("Relics", [("Old Comrades", 15, True, "i_standard"), ("War Drums", 15, True, "i_bell"), ("Hiring Sergeant", 15, False, "i_castle"),
                ("Fletchers' Guild", 15, False, "i_up"), ("Crest", 15, False, "i_tshield"), ("Field Medic", 15, False, "i_crystal"), ("Iron Wall", 15, False, "i_tshield")]),
    ("Starting perks", [("Full Coffers", 0, True, "i_seal"), ("Fortified", 0, True, "i_castle"), ("Veteran", 25, False, "i_helm"),
                        ("Tactician", 25, False, "i_up"), ("Master Builder", 25, False, "i_hammer"), ("Collector", 25, False, "i_standard")]),
]
UPTS = 72
ra = []
for ri, (rtitle, items) in enumerate(ra_rows):
    sh = []
    for k, (lab, pr, bt, sym) in enumerate(items):
        sh.append(ra_shield(lab, pr, bt, can=(not bt and pr <= UPTS), need=(pr - UPTS if (not bt and pr > UPTS) else None),
                            focus=(ri == 0 and k == 1), sym=sym, color=["#2c5aa8", "#7b2d4f", "#2d7a4c"][ri]))
    ra.append(f'<div class="abs" style="left:40px;top:{100 + ri*208}px;width:1200px"><div class="sc" style="color:#efe7d4;font-size:17px;margin-bottom:8px">{rtitle.upper()}</div>'
              f'<div style="display:flex;gap:46px">{"".join(sh)}</div></div>')
roll = (bg("hub.jpg", blur=10) + '<div class="abs" style="inset:0;background:#17141bb0"></div>'
        + f'<div class="abs" style="left:40px;top:18px;color:#efe7d4;display:flex;align-items:baseline;gap:20px"><span class="gt" style="font-size:50px">Roll of Arms</span>'
        + f'<span style="font:800 30px Alegreya Sans">{use("i_key", 26, 26, "#7fa6e6")} {UPTS}</span><span style="font:500 18px Alegreya Sans">Unlock Points</span></div>'
        + "".join(ra)
        + help_line(f'<b>Walls 2</b> · {use("i_key",16,16,"#2c5aa8")} 80 · +5 max castle (45 → 50) · need 8 more<span style="flex:1"></span>{gl("A")} buy · {gl("B")} back', 0, 740, 1280))
out("24_roll_of_arms", "", roll)


# ============================================================ RUN END (loss), RUN END (win)
def run_end(name, win):
    line = ('"Dawn. You kept your word, and the wall."' if win else '"The gate fell, not us. Next time I stand at it."')
    hook = "Your army is gone at dawn. She stays."
    left = (f'<div class="abs" style="left:40px;top:0;width:380px;height:800px"><div class="abs hard" style="left:0;top:0;width:380px">'
            f'<div class="ban" style="height:740px;background:repeating-linear-gradient(0deg,#0000 0 7px,#00000022 7px 9px),var(--azure)"></div></div>'
            f'<img class="abs" src="../a/talk_isolde.png" style="left:-40px;top:60px;height:820px;filter:drop-shadow(6px 0 0 #17141b)"></div>'
            f'<div class="abs" style="left:40px;top:560px;width:400px;z-index:20"><div class="sab" style="padding:10px 14px;font:500 20px/1.3 Alegreya Sans;box-shadow:0 0 0 2px #efe7d4">'
            f'<b>Isolde:</b> {line}</div><div class="cloth" style="padding:6px 14px;font:italic 500 18px Alegreya Sans">{hook}</div></div>')
    r1 = (('The castle held. Dawn of day 5.', 'Level 1 open with Isolde: enemies ×1.1') if win else
          ('The gate fell. Night 3.', 'Lost because: "Their Ambushers jumped your archers."'))
    pts, total = (58, 112) if win else (27, 81)
    bar = ('<div style="position:relative;height:16px;background:#17141b22;margin-top:6px">'
           f'<i style="position:absolute;left:0;top:0;bottom:0;width:{min(100,total/1.3):.0f}%;background:var(--azure)"></i>'
           + "".join(f'<b style="position:absolute;left:{p/1.3:.0f}%;top:-4px;bottom:-4px;width:2px;background:#17141b"></b>' for p in (40, 60, 70, 80, 90, 130)) + '</div>')
    nxt = ('<span class="sc" style="background:#2c5aa8;color:#efe7d4;padding:0 6px">CAN BUY: WALLS 2</span>' if win else 'Next: Walls 2, 80 points')
    rows = [
        (use("i_castle", 28, 28), f'<b>{r1[0]}</b><div style="font-size:18px">{r1[1]}</div>'),
        (use("i_key", 28, 28, "#2c5aa8"), f'<b>Unlock Points +{pts} → {total}</b> · {nxt}{bar}'),
        ('<span class="hg" style="font-size:26px"></span>', '<b>Isolde · Heart 3</b><div style="font-size:18px">win a fight with Isolde + 3 other Knights · 2 / 3</div>'),
        (use("arms_merc_captain", 24, 29), '<b>Top bond: Greta</b> +9 · Heart 1 · 21 / 100'),
        (use("i_standard", 28, 28), '<b>Held with 3 Knights</b> <span class="sc" style="background:#17141b;color:#efe7d4;padding:0 5px;font-size:12px">NEW</span>' if win else
         '<b>Boss beaten with no castle lost</b> <span class="sc" style="background:#17141b;color:#efe7d4;padding:0 5px;font-size:12px">NEW</span>'),
    ]
    rh = "".join(f'<div class="cloth pen hard2" style="display:flex;align-items:center;gap:14px;padding:10px 34px 10px 14px;font:500 20px/1.25 Alegreya Sans;min-height:66px">'
                 f'<div style="width:30px;display:flex;justify-content:center;flex:none">{i}</div><div style="flex:1">{t}</div></div>' for i, t in rows)
    title = "The castle held" if win else "The gate fell"
    right = (f'<div class="abs" style="left:480px;top:40px;width:760px;display:flex;flex-direction:column;gap:10px">'
             f'<div class="gt" style="font-size:54px;color:#efe7d4;text-shadow:3px 3px 0 #000">{title}</div>{rh}</div>')
    foot = (f'<div class="abs" style="left:480px;top:700px;display:flex;gap:14px;align-items:center">'
            + "".join(f'<div class="sab" style="padding:8px 12px;font:700 18px Alegreya Sans;box-shadow:inset 0 0 0 2px #efe7d4">{gl(g, True)} {t}</div>'
                      for g, t in [("Y", "More"), ("X", "Roll of Arms"), ("B", "Title")]) + '</div>')
    story = "" if win else pennant('Next run with Story help?', 940, 600, w=320)
    bgimg = ('<div class="abs" style="inset:0;background:url(../a/plate_clear.jpg) center/cover;filter:brightness(.8) saturate(.8) sepia(.3)"></div>' if win else
             '<div class="abs" style="inset:0;background:url(../a/plate_moon.jpg) center/cover;filter:brightness(.45) saturate(.7)"></div>')
    out(name, "", bgimg + '<div class="abs" style="inset:0;background:linear-gradient(90deg,#17141b00 30%,#17141bcc 60%)"></div>'
        + left + right + foot + story + seal("ONE MORE<br>RUN", 1130, 650, 126, glyph="A", focus=True))


run_end("25_run_end_loss", False)
run_end("26_run_end_win", True)


# ============================================================ PARTNER PICK, GALLERY, TITLE, PAUSE
rail = [("isolde", True, False), ("maren", False, False), ("greta", False, False), ("elodie", False, False), ("sera", False, False),
        ("wren", False, True), ("kes", False, True), ("astrid", False, True)]
rh = "".join(f'<div style="position:relative;display:flex;flex-direction:column;align-items:center;gap:4px;{"transform:translateY(-6px);" if on else ""}">'
             f'<div style="opacity:{.45 if lk else 1}">{use(U[u][4], 84 if on else 68, 101 if on else 82)}</div>'
             f'<div style="font:700 14px/1.1 Alegreya Sans;color:#efe7d4;text-align:center;width:76px">{"Story coming soon" if lk else U[u][0]}</div>'
             f'{"<div class=fwrap style=left:-6px;top:-8px;right:-6px;bottom:-6px></div>" if on else ""}</div>' for u, on, lk in rail)
pp = (bg("plate_clear.jpg", blur=8)
      + '<div class="abs hard" style="left:70px;top:0;width:440px"><div class="ban" style="height:770px;background:repeating-linear-gradient(0deg,#0000 0 7px,#00000022 7px 9px),var(--azure)"></div></div>'
      + '<img class="abs" src="../a/talk_isolde.png" style="left:40px;top:40px;height:900px;filter:drop-shadow(6px 0 0 #17141b)">'
      + f'<div class="abs" style="left:560px;top:40px;width:680px;color:#efe7d4"><div class="sc" style="font-size:16px">CHOOSE YOUR PARTNER</div>'
      + f'<div style="display:flex;align-items:center;gap:14px;margin-top:4px">{use("arms_knight_commander", 60, 72)}<div><div class="gt" style="font-size:60px">Isolde Varn</div>'
      + f'<div style="font:700 20px Alegreya Sans">Knight-Commander · 31 · front line, tank</div></div>'
      + f'<span class="cloth sc" style="color:#17141b;font-size:13px;padding:2px 8px;margin-left:auto;align-self:flex-start">SUGGESTED FOR RUN 1</span></div>'
      + f'<div class="cloth hard2" style="color:#17141b;margin-top:16px;padding:14px 18px;font:500 22px/1.35 Alegreya Sans">"She holds the front line, and expects you to hold it too."</div>'
      + f'<div style="display:flex;gap:10px;margin-top:14px">' + "".join(
          f'<div class="cloth hard2" style="color:#17141b;display:flex;align-items:center;gap:6px;padding:6px 12px;font:800 18px Alegreya Sans">{use("trait_"+t+"_1",22,26)}{TRAIT_FULL.get(t,TRAIT_NAME[t])}</div>' for t in ["royal_guard", "knight", "cleric"])
      + '</div>'
      + f'<div class="sab" style="margin-top:14px;padding:10px 14px;box-shadow:0 0 0 2px #efe7d4;font:700 19px/1.5 Alegreya Sans">'
      + f'<div><i class="hg"></i>Next: Heart 3 · win with Isolde + 3 Knights</div><div>{use("i_standard",18,18,"#efe7d4")} Best: Level 2 · Next: Reroll {coin(3)}</div></div></div>'
      + f'<div class="abs" style="left:560px;top:556px;display:flex;gap:6px;align-items:flex-end">{rh}</div>'
      + help_line(f'<b>Isolde Varn</b> · she starts on your bench every night<span style="flex:1"></span>{gl("L1")}{gl("R1")} switch · {gl("A")} pick', 0, 740, 1080)
      + seal("PICK<br>ISOLDE", 1130, 640, 120, glyph="A"))
out("27_partner_pick", "", pp)

cg_tasks = ["", "", "Win with Isolde + 3 other Knights at 60 bond", "Reach 80 bond", "Reach 100 and win a run with her after Heart 4"]
cgs = "".join(f'<div style="width:186px;height:124px;position:relative;{"background:url(../a/card_isolde.jpg) center 20%/cover;" if k < 2 else "background:#17141b;"}box-shadow:0 0 0 2px #efe7d4">'
              f'<div class="sc" style="position:absolute;left:0;right:0;bottom:0;background:#17141bd0;color:#efe7d4;font-size:13px;padding:2px 6px">HEART {k+1}{" · NEW" if k==1 else ""}</div>'
              + ("" if k < 2 else f'<div style="position:absolute;inset:0 0 20px;display:flex;align-items:center;justify-content:center;padding:0 10px;text-align:center;color:#efe7d4;font:500 15px/1.2 Alegreya Sans">{cg_tasks[k]}</div>')
              + ('<div class="fwrap" style="left:-7px;top:-7px;right:-7px;bottom:-7px"></div>' if k == 1 else "") + '</div>' for k in range(5))
gal = (bg("day0.jpg", blur=8)
       + f'<div class="abs" style="left:40px;top:24px;color:#efe7d4;display:flex;gap:16px;align-items:baseline"><span class="gt" style="font-size:48px">Gallery</span><span style="font:700 18px Alegreya Sans">{gl("L1",True)} {gl("R1",True)} switch · 1 of 20</span></div>'
       + f'<div class="abs hard" style="left:40px;top:100px;width:300px"><div class="ban" style="height:600px;background:repeating-linear-gradient(0deg,#0000 0 7px,#00000022 7px 9px),var(--azure);display:flex;flex-direction:column;align-items:center;padding-top:30px;color:#efe7d4">'
       + q.replace('width="190" height="228"', 'width="200" height="240"').replace('<rect x="0" y="60" width="50" height="60" fill="#2c5aa8"/>', '').replace('<circle cx="75" cy="88" r="13" fill="#c9577a" stroke="#8e3a55" stroke-width="2"/>', '')
       + '<div class="gt" style="font-size:40px;margin-top:10px">Isolde Varn</div><div style="font:700 19px Alegreya Sans"><i class="hg"></i>Heart 2 · 44 / 100</div>'
       + '<div class="sc" style="font-size:13px;margin-top:14px">BEST WINS</div><div style="display:flex;gap:6px;margin-top:4px">'
       + "".join(f'<div style="width:26px;height:32px;background:{"#efe7d4" if k<2 else "#ffffff22"};clip-path:path(\'M0 0H26V15C26 24 19 29 13 32C7 29 0 24 0 15Z\');text-align:center;font:800 13px/24px Alegreya Sans;color:#17141b">{k+1 if k<2 else ""}</div>' for k in range(5))
       + '</div></div></div>'
       + f'<div class="abs" style="left:380px;top:100px;width:870px"><div class="sc" style="color:#efe7d4;font-size:16px;margin-bottom:8px">HER 5 HEARTS</div>'
       + f'<div style="display:flex;gap:12px">{cgs}</div>'
       + '<div class="sc" style="color:#efe7d4;font-size:16px;margin:24px 0 8px">LETTERS AND LINES</div>'
       + '<div style="display:flex;gap:10px">' + "".join(f'<div class="cloth hard2" style="padding:10px 14px;font:700 18px Alegreya Sans">{t}</div>' for t in ["Welcome chat", "Heart 1 chat", "Heart 2 chat", "Hang Out lines · 9 / 18"]) + '</div>'
       + '<div class="sc" style="color:#efe7d4;font-size:16px;margin:24px 0 8px">PARTNER PERKS</div>'
       + '<div style="display:flex;gap:10px">' + "".join(f'<div class="cloth hard2" style="padding:10px 14px;font:500 18px Alegreya Sans;{"opacity:.55" if k else ""}"><b>{a}</b> · {t}</div>' for k, (a, t) in enumerate([("Front Oath", "+25% health in the front row"), ("Last Stand", "at Heart 4")])) + '</div></div>'
       + help_line(f'<b>Heart 2 scene</b> · New · play it again<span style="flex:1"></span>{gl("A")} play · {gl("B")} back', 0, 740, 1280))
out("28_gallery", "", gal)

cont = ('<div class="abs seal" style="left:70px;top:296px;width:100px;height:100px;font-size:16px"><span class="gl wide lin" style="height:22px;font-size:12px;margin-bottom:4px">A</span>CONTINUE</div>'
        '<div class="abs" style="left:63px;top:289px;width:114px;height:114px;border-radius:50%;border:3px dashed var(--or);box-shadow:0 0 0 2px var(--sable),inset 0 0 0 2px var(--sable)"></div>')
title_pg = (bg("plate_moon.jpg") + '<div class="abs" style="inset:0;background:linear-gradient(90deg,#17141be8 0 32%,#17141b00 62%)"></div>'
            + '<img class="abs" src="../a/u_astrid.png" style="left:880px;top:300px;height:460px;filter:drop-shadow(0 0 2px #000)">'
            + '<img class="abs" src="../a/talk_isolde.png" style="left:640px;top:110px;height:760px;filter:drop-shadow(0 0 2px #000)">'
            + '<div class="abs" style="left:70px;top:50px;color:#efe7d4"><div class="gt" style="font-size:64px;line-height:.95;text-shadow:4px 4px 0 #000">Summoned<br>to Save the<br>Princess</div>'
            + '<div class="sc" style="font-size:14px;margin-top:8px;opacity:.8">WORKING TITLE</div></div>'
            + cont
            + f'<div class="abs" style="left:190px;top:312px;color:#efe7d4;font:700 18px/1.3 Alegreya Sans">Run 6 · Night 3 · Isolde<div style="display:flex;gap:4px;margin-top:4px">'
            + "".join(f'<div style="width:28px;height:32px;background:{c};clip-path:path(\'M0 0H28V15C28 25 20 30 14 32C8 30 0 25 0 15Z\');font:800 13px/24px Alegreya Sans;text-align:center;color:#17141b">{t}</div>' for c, t in [("#efe7d4", "−4"), ("#efe7d4", ""), ("#ffffff33", ""), ("#ffffff33", "")])
            + '</div></div>'
            + '<div class="abs" style="left:70px;top:430px;display:flex;flex-direction:column;gap:10px">'
            + "".join(f'<div class="cloth pen hard2" style="width:300px;padding:8px 26px 8px 14px;font:800 21px Alegreya Sans">{t}</div>' for t in ["New run", "Roll of Arms", "Gallery", "Settings", "Quit"])
            + '</div>')
out("29_title", "", title_pg)

pause = (bg("plate_clear.jpg", blur=6) + '<div class="abs" style="inset:0;background:#17141b99"></div>'
         + '<div class="abs hard" style="left:90px;top:0;width:320px"><div class="ban" style="height:560px;background:var(--sable);box-shadow:inset 0 0 0 2px #efe7d4;padding:40px 24px;color:#efe7d4">'
         + '<div class="gt" style="font-size:44px;margin-bottom:20px">Paused</div>'
         + "".join('<div style="margin-bottom:10px">' + penf(("cloth" if k == 1 else "sab") + " pen", "padding:8px 26px 8px 12px;font:800 21px Alegreya Sans;" + ("color:#17141b" if k == 1 else "box-shadow:inset 0 0 0 2px #efe7d4"), t, k == 1) + '</div>' for k, t in enumerate(["Resume", "Settings", "Tips", "Assist", "Quit to Menu", "Give up run"]))
         + '</div></div>'
         + '<div class="abs cloth hard" style="left:470px;top:60px;width:740px;padding:18px 24px">'
         + '<div style="display:flex;gap:6px;margin-bottom:14px">' + "".join(f'<div class="{"sab" if k==4 else ""}" style="padding:6px 12px;font:800 17px Alegreya Sans;{"box-shadow:inset 0 0 0 2px #17141b" if k!=4 else ""}">{t}</div>' for k, t in enumerate(["Audio", "Video", "Controls", "Gameplay", "Accessibility", "Content"])) + '</div>'
         + "".join(f'<div style="display:flex;justify-content:space-between;align-items:center;padding:9px 0;border-bottom:1px solid #17141b22;font:500 20px Alegreya Sans"><span>{k}</span><b class="sab" style="padding:3px 12px;font-weight:800">{v}</b></div>'
                   for k, v in [("Text size", "100%"), ("Subtitles background", "50%"), ("High contrast", "Off"), ("Reduced motion", "Off"), ("Screen shake", "60"),
                                ("Flash strength", "60"), ("Line display time", "×1"), ("Color-blind mode", "Off"), ("Hatching", "On")])
         + '</div>' + help_line(f'<b>Settings</b> · how the game looks and feels, never the fight math<span style="flex:1"></span>{gl("A")} open · {gl("B")} resume', 0, 740, 1280))
out("30_pause_settings", "", pause)


if __name__ == "__main__":
    for f in HERE.glob("[0-9]*.html"):
        f.unlink()
    for n, h in PAGES.items():
        (HERE / f"{n}.html").write_text(h)
    print(len(PAGES), "pages")
